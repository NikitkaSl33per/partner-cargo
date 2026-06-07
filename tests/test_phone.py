from app.services.phone import normalize_optional_phone, normalize_phone


def test_normalize_kz_phone_prefixes_to_canonical_plus_seven():
    assert normalize_phone("+77002583798") == "+77002583798"
    assert normalize_phone("77002583798") == "+77002583798"
    assert normalize_phone("87002583798") == "+77002583798"
    assert normalize_phone("7002583798") == "+77002583798"


def test_normalize_optional_phone_keeps_missing_values():
    assert normalize_optional_phone(None) is None
    assert normalize_optional_phone("") is None
