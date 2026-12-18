from fastapi.testclient import TestClient

import main


def client():
    return TestClient(main.app)


def test_health_routes_report_engines_without_paths():
    with client() as http:
        live = http.get("/health/live")
        assert live.status_code == 200
        assert live.json()["status"] == "live"
        ready = http.get("/health/ready")
        assert ready.status_code == 200
        payload = ready.json()
        assert payload["status"] == "ready"
        assert payload["zero_raw_audio_retention"] is True
        assert set(payload["engines"]) == {"vad", "diarization", "stt"}


def test_gate_accepts_doc07_fixtures():
    fixtures = [
        ("تمام يا خالد هبعتلك الـ API spec يوم التلات الصبح إن شاء الله", "commitment_by_me", True),
        ("دينا قالت هتبعت الـ Q3 roadmap يوم الجمعة", "commitment_to_me", True),
        ("الجو النهاردة حر أوي، تشرب شاي ولا قهوة؟", "casual_smalltalk", False),
    ]
    with client() as http:
        for text, expected_class, worth in fixtures:
            response = http.post(
                "/v1/utterances/gate",
                json={"device_id": f"api-{expected_class}", "utterances": [{"sequence_id": "u1", "text": text}]},
            )
            assert response.status_code == 200
            payload = response.json()
            if worth:
                assert payload["status"] == "distilled"
                assert payload["kept"][0]["segment_type"] == expected_class
                assert payload["kept"][0]["worth_remembering"] is True
                assert payload["system2_tokens_spent"] == 1
            else:
                assert payload["status"] == "dropped_in_ram"
                assert payload["kept_count"] == 0
                assert payload["system2_tokens_spent"] == 0
                assert payload["dropped_in_ram"] == 1


def test_pause_and_resume_flow_through_api():
    with client() as http:
        paused = http.post(
            "/v1/privacy/command",
            json={"device_id": "api-device", "text": "يا لايف أوس وقف الاستماع"},
        )
        assert paused.status_code == 200
        assert paused.json()["status"] == "voice_paused"
        blocked = http.post(
            "/v1/utterances/gate",
            json={"device_id": "api-device", "utterances": [{"sequence_id": "u1", "text": "هبعتلك الملف"}]},
        )
        assert blocked.json()["status"] == "listening_paused"
        resumed = http.post("/v1/privacy/resume", json={"device_id": "api-device"})
        assert resumed.json()["status"] == "listening"


def test_invalid_policy_returns_problem_json():
    with client() as http:
        response = http.post(
            "/v1/utterances/gate",
            json={
                "utterances": [],
                "policy": {"prayer_windows": [{"start_minute": 1500, "end_minute": 10}]},
            },
        )
        assert response.status_code == 400
        body = response.json()
        assert body["code"] == "sensory_validation_error"
        assert body["instance"] == "/v1/utterances/gate"


def test_audio_process_without_stt_uses_fallback_utterances_and_wipes_audio():
    with client() as http:
        response = http.post(
            "/v1/audio/process",
            json={
                "device_id": "edge-node",
                "sequence_id": "seq-1",
                "audio_chunks_base64": ["AAECAw=="],
                "fallback_utterances": [
                    {"sequence_id": "u1", "text": "دينا قالت هتبعت الـ Q3 roadmap يوم الجمعة"}
                ],
            },
        )
        assert response.status_code == 200
        body = response.json()
        assert body["status"] == "distilled"
        assert body["raw_audio_bytes_wiped"] == 4
        assert body["raw_bytes_retained"] == 0


def test_audio_process_without_stt_returns_503():
    with client() as http:
        response = http.post(
            "/v1/audio/process",
            json={
                "device_id": "edge-node-2",
                "sequence_id": "seq-2",
                "audio_chunks_base64": ["AAECAw=="],
            },
        )
        assert response.status_code == 503
        assert response.json()["code"] == "sensory_stt_unavailable"
