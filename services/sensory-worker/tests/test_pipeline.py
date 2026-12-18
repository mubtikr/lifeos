import base64
import math
import struct
from datetime import datetime, timezone

from audio import (
    SAMPLE_RATE,
    AcousticDiarizer,
    EnergyVad,
    decode_pcm16_base64,
    encode_wav,
    pcm16_to_float_samples,
    resample_linear,
)
from engines import EngineConfig, Engines
from pipeline import SensoryPipeline, Utterance
from privacy import SanctuaryPolicy


class FakeTranscriber:
    name = "fake_local_stt"

    def __init__(self, texts):
        self.texts = list(texts)

    def transcribe(self, samples, sample_rate=SAMPLE_RATE):
        if not self.texts:
            return ""
        return self.texts.pop(0)


def tone(frequency, seconds, amplitude=0.25, rate=SAMPLE_RATE):
    count = int(seconds * rate)
    return [amplitude * math.sin(2 * math.pi * frequency * index / rate) for index in range(count)]


def silence(seconds, rate=SAMPLE_RATE):
    return [0.0] * int(seconds * rate)


def pcm16_b64(samples):
    raw = bytearray()
    for sample in samples:
        raw.extend(struct.pack("<h", int(max(-1.0, min(1.0, sample)) * 32767)))
    return base64.b64encode(bytes(raw)).decode(), len(raw)


def make_pipeline(texts):
    engines = Engines(
        vad=EnergyVad(),
        diarizer=AcousticDiarizer(),
        transcriber=FakeTranscriber(texts),
        config=EngineConfig(),
    )
    return SensoryPipeline(engines)


def test_energy_vad_splits_speech_and_drops_silence():
    samples = tone(440, 0.6) + silence(0.6) + tone(880, 0.6)
    segments = EnergyVad().segment(samples)
    assert len(segments) == 2
    assert segments[0].start_seconds < segments[1].start_seconds
    assert EnergyVad().segment(silence(1.0)) == []


def test_acoustic_diarizer_separates_distinct_voices():
    segments = EnergyVad().segment(tone(440, 0.6) + silence(0.6) + tone(3000, 0.6) + silence(0.6) + tone(440, 0.6))
    labels = AcousticDiarizer().assign(segments)
    assert len(labels) == 3
    assert labels[0] == labels[2]
    assert labels[0] != labels[1]


def test_audio_codec_helpers():
    s = tone(440, 0.1)
    b64, size = pcm16_b64(s)
    decoded = decode_pcm16_base64([b64])
    assert len(decoded) == size
    assert len(pcm16_to_float_samples(decoded)) == len(s)
    assert len(resample_linear(s, SAMPLE_RATE, 8000)) == len(s) // 2
    wav = encode_wav(s)
    assert wav[:4] == b"RIFF"


def test_pipeline_commitment_keeps_and_wipes_raw_audio():
    pipeline = make_pipeline(
        ["تمام يا خالد هبعتلك الـ API spec يوم التلات الصبح إن شاء الله"]
    )
    samples = tone(440, 0.6) + silence(0.5)
    b64, size = pcm16_b64(samples)
    result = pipeline.process_audio(
        device_id="device-1",
        sequence_id="seq-1",
        audio_chunks_base64=[b64],
    )
    assert result["status"] == "distilled"
    assert result["kept_count"] == 1
    assert result["dropped_in_ram"] == 0
    assert result["system2_tokens_spent"] == 1
    assert result["raw_audio_bytes_wiped"] == size
    assert result["raw_bytes_retained"] == 0
    kept = result["kept"][0]
    assert kept["segment_type"] == "commitment_by_me"
    assert kept["person"] == "خالد"
    assert kept["speaker_role_or_id"].startswith("Speaker_")
    assert pipeline.state.buffers == {}


def test_pipeline_smalltalk_drops_locally_with_zero_tokens():
    pipeline = make_pipeline(["الجو النهاردة حر أوي، تشرب شاي ولا قهوة؟"])
    b64, size = pcm16_b64(tone(440, 0.6))
    result = pipeline.process_audio(
        device_id="device-1",
        sequence_id="seq-smalltalk",
        audio_chunks_base64=[b64],
    )
    assert result["status"] == "dropped_in_ram"
    assert result["kept_count"] == 0
    assert result["dropped_in_ram"] == 1
    assert result["system2_tokens_spent"] == 0
    assert result["raw_audio_bytes_wiped"] == size
    assert pipeline.state.recent_count("device-1") == 0


def test_voice_pause_and_forget_wipe_state():
    pipeline = make_pipeline(
        [
            "تمام يا خالد هبعتلك الـ API spec يوم التلات الصبح إن شاء الله",
            "يا لايف أوس وقف الاستماع",
            "هبعتلك تقرير الربع",
            "LifeOS forget the last 5 minutes",
        ]
    )
    b64, _ = pcm16_b64(tone(440, 0.6))
    first = pipeline.process_audio(
        device_id="device-1", sequence_id="seq-1", audio_chunks_base64=[b64]
    )
    assert first["status"] == "distilled"
    assert pipeline.state.recent_count("device-1") == 1
    paused = pipeline.process_audio(
        device_id="device-1", sequence_id="seq-2", audio_chunks_base64=[b64]
    )
    assert paused["status"] == "voice_paused"
    assert paused["voice_command"] == "pause_listening"
    assert paused["wiped_utterances"] == 1
    assert paused["raw_audio_bytes_wiped"] > 0
    blocked = pipeline.process_audio(
        device_id="device-1", sequence_id="seq-3", audio_chunks_base64=[b64]
    )
    assert blocked["status"] == "listening_paused"
    assert blocked["raw_audio_bytes_wiped"] > 0
    assert pipeline.resume("device-1")["listening_paused"] is False
    again = pipeline.process_audio(
        device_id="device-1", sequence_id="seq-4", audio_chunks_base64=[b64]
    )
    assert again["status"] == "distilled"
    forgotten = pipeline.process_audio(
        device_id="device-1", sequence_id="seq-5", audio_chunks_base64=[b64]
    )
    assert forgotten["status"] == "voice_forgotten"
    assert forgotten["wiped_utterances"] == 1
    assert pipeline.state.recent_count("device-1") == 0


def test_sanctuary_blocks_audio_and_wipes_bytes():
    pipeline = make_pipeline(["تمام يا خالد هبعتلك الملف"])
    policy = SanctuaryPolicy.from_dict(
        {
            "utc_offset_minutes": 120,
            "prayer_windows": [{"start_minute": 720, "end_minute": 750}],
        }
    )
    now = datetime(2026, 12, 18, 10, 5, tzinfo=timezone.utc)
    b64, size = pcm16_b64(tone(440, 0.6))
    result = pipeline.process_audio(
        device_id="device-2",
        sequence_id="seq-s",
        audio_chunks_base64=[b64],
        policy=policy,
        now=now,
    )
    assert result["status"] == "sanctuary_muted"
    assert result["sanctuary_reason"] == "prayer_window"
    assert result["device_status"] == "sanctuary_muted"
    assert result["raw_audio_bytes_wiped"] == size
    assert pipeline.state.buffers == {}


def test_gate_endpoint_logic_drops_smalltalk_and_keeps_promises():
    pipeline = make_pipeline([])
    result = pipeline.gate_utterances(
        [
            Utterance("u1", "دينا قالت هتبعت الـ Q3 roadmap يوم الجمعة"),
            Utterance("u2", "الجو النهاردة حر أوي، تشرب شاي ولا قهوة؟"),
        ],
        device_id="device-3",
    )
    assert result["status"] == "distilled"
    assert result["kept_count"] == 1
    assert result["dropped_in_ram"] == 1
    assert result["kept"][0]["segment_type"] == "commitment_to_me"
    assert result["kept"][0]["person"] == "دينا"
    assert result["system2_tokens_spent"] == 1
