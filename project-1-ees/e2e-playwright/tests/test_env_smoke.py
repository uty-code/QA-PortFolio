import pytest
from playwright.sync_api import Page

from pages.base_page import BasePage


@pytest.mark.env
def test_playwright_environment_ready(page: Page, ees_base_url: str) -> None:
    """Verify Python + Pytest + Playwright + Chromium runs without external server."""
    base_page = BasePage(page, ees_base_url)
    page.set_content("<h1>EES QA Playwright Ready</h1>")
    heading = page.get_by_role("heading", name="EES QA Playwright Ready")
    base_page.expect_visible(heading)
