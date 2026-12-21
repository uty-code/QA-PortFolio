import os
from pathlib import Path

import pytest
from dotenv import load_dotenv

load_dotenv()


def pytest_configure(config):
    reports_dir = Path(__file__).parent / "reports"
    reports_dir.mkdir(parents=True, exist_ok=True)


@pytest.fixture(scope="session")
def ees_base_url() -> str:
    """Return target EES application base URL."""
    return os.getenv("EES_BASE_URL", "http://localhost:8080").rstrip("/")
