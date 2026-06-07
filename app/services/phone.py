def normalize_phone(phone: str) -> str:
    digits = "".join(ch for ch in phone.strip() if ch.isdigit())

    if len(digits) == 11 and digits[0] in {"7", "8"}:
        return f"+7{digits[1:]}"

    if len(digits) == 10:
        return f"+7{digits}"

    if phone.strip().startswith("+") and digits:
        return f"+{digits}"

    return phone.strip()


def normalize_optional_phone(phone: str | None) -> str | None:
    if phone is None:
        return None

    normalized = normalize_phone(phone)
    return normalized or None
