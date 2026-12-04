import os
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[1]
for lambda_dir in (ROOT / "src" / "lambdas").iterdir():
    if lambda_dir.is_dir():
        sys.path.insert(0, str(lambda_dir))


@pytest.fixture(autouse=True)
def fake_aws(monkeypatch):
    """Credenciales falsas: ninguna prueba puede tocar una cuenta real."""
    monkeypatch.setenv("AWS_ACCESS_KEY_ID", "testing")
    monkeypatch.setenv("AWS_SECRET_ACCESS_KEY", "testing")
    monkeypatch.setenv("AWS_SESSION_TOKEN", "testing")
    monkeypatch.setenv("AWS_DEFAULT_REGION", "us-east-1")
    monkeypatch.delenv("AWS_PROFILE", raising=False)


@pytest.fixture
def data_dir() -> Path:
    return ROOT / "data"
