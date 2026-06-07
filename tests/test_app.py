from fastapi import FastAPI

from app.main import app


def test_fastapi_app_imports():
    assert isinstance(app, FastAPI)
