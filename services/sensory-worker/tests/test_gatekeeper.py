import gatekeeper


def test_doc07_fixture_1_is_commitment_by_me():
    text = "تمام يا خالد هبعتلك الـ API spec يوم التلات الصبح إن شاء الله"
    result = gatekeeper.classify(text)
    assert result.segment_type == "commitment_by_me"
    assert result.worth_remembering is True
    assert result.live_whisper_urgency == 2
    assert gatekeeper.extract_person(text) == "خالد"
    assert "API" in gatekeeper.extract_focus_terms(text)


def test_doc07_fixture_2_is_commitment_to_me():
    text = "دينا قالت هتبعت الـ Q3 roadmap يوم الجمعة"
    result = gatekeeper.classify(text)
    assert result.segment_type == "commitment_to_me"
    assert result.worth_remembering is True
    assert result.live_whisper_urgency == 2
    assert gatekeeper.extract_person(text) == "دينا"
    assert "Q3" in gatekeeper.extract_focus_terms(text)


def test_doc07_fixture_3_smalltalk_is_dropped():
    text = "الجو النهاردة حر أوي، تشرب شاي ولا قهوة؟"
    result = gatekeeper.classify(text)
    assert result.segment_type == "casual_smalltalk"
    assert result.worth_remembering is False
    assert result.live_whisper_urgency == 0


def test_noise_and_fillers_are_ignored():
    assert gatekeeper.classify("اممم").segment_type == "noise_ignore"
    assert gatekeeper.classify("   ").segment_type == "noise_ignore"
    assert gatekeeper.classify("يعني اه").worth_remembering is False


def test_meeting_family_people_and_idea_classes():
    assert gatekeeper.classify("اتفقنا على خطة الإطلاق").segment_type == "meeting_decision"
    assert gatekeeper.classify("عيد ميلاد ماما بكرة").segment_type == "family_moment"
    assert gatekeeper.classify("خالد بيفضل الاجتماعات الصبح").segment_type == "people_insight"
    assert gatekeeper.classify("فكرة حلوة للأرشيف").segment_type == "idea_second_brain"


def test_voice_commands_detected_in_arabic_and_english():
    assert gatekeeper.pause_requested("يا لايف أوس وقف الاستماع")
    assert gatekeeper.pause_requested("LifeOS pause")
    assert not gatekeeper.pause_requested("هبعتلك الملف بكرة")
    assert gatekeeper.forget_requested("يا لايف أوس انسى آخر 5 دقايق")
    assert gatekeeper.forget_requested("forget the last 5 minutes")
    assert not gatekeeper.forget_requested("تمام يا خالد")
    assert gatekeeper.privacy_command("LifeOS forget the last 5 minutes") == "forget_last_5_minutes"


def test_normalize_arabic_keeps_words_matchable():
    assert gatekeeper.normalize("إزاي  حَالِك يا أحمد؟") == "ازاي حالك يا احمد؟"
