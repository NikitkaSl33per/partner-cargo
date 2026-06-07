from pydantic import BaseModel, EmailStr


class RequestReset(BaseModel):
    email: EmailStr


class ResetPassword(BaseModel):
    email: EmailStr
    code: str
    new_password: str
