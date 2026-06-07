from pydantic import BaseModel, ConfigDict, EmailStr, Field, StringConstraints, constr
from typing import Annotated, Optional


class RegisterUser(BaseModel):
    username: str
    email: EmailStr
    phone: str = Field(..., min_length=3, max_length=50)
    password: constr(min_length=6)


class LoginUser(BaseModel):
    phone: str
    password: str


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"


class ForgotPasswordRequest(BaseModel):
    phone: Annotated[
        str,
        StringConstraints(
            strip_whitespace=True,
            min_length=10,
            max_length=15,
            pattern=r"^\+?\d{10,15}$",
        ),
    ]


class ResetPasswordRequest(BaseModel):
    phone: Annotated[
        str,
        StringConstraints(
            strip_whitespace=True,
            min_length=10,
            max_length=15,
            pattern=r"^\+?\d{10,15}$",
        ),
    ]
    code: Annotated[
        str,
        StringConstraints(strip_whitespace=True, min_length=4, max_length=6),
    ]
    new_password: Annotated[str, Field(min_length=6, max_length=128)]


class UserMeOut(BaseModel):
    id: int
    username: str
    email: str
    phone: str
    is_verified: bool
    role: str
    pickup_point_id: Optional[int] = None

    model_config = ConfigDict(from_attributes=True)
