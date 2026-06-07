import re

from pydantic import BaseModel, field_validator


class ChangePasswordRequest(BaseModel):
    old_password: str
    new_password: str

    @field_validator("new_password")
    @classmethod
    def validate_new_password(cls, value):
        if len(value) < 6:
            raise ValueError("Пароль должен быть не короче 6 символов")
        if not re.search(r"[A-Za-zА-Яа-я]", value):
            raise ValueError("Пароль должен содержать хотя бы одну букву")
        if not re.search(r"\d", value):
            raise ValueError("Пароль должен содержать хотя бы одну цифру")
        return value
