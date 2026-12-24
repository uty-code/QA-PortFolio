import os
from pathlib import Path

import pytest
from dotenv import load_dotenv

load_dotenv()


def pytest_configure(config):
    reports_dir = Path(__file__).parent / "reports"
    reports_dir.mkdir(parents=True, exist_ok=True)


def require_env(key: str) -> str:
    """Return required env var or raise RuntimeError (never masked by xfail)."""
    value = os.getenv(key)
    if not value:
        raise RuntimeError(f".env 파일(또는 CI secrets)에 {key} 환경변수를 설정해 주세요.")
    return value


@pytest.fixture(scope="session")
def ees_base_url() -> str:
    """Return target EES application base URL."""
    return os.getenv("EES_BASE_URL", "http://localhost:8080").rstrip("/")
