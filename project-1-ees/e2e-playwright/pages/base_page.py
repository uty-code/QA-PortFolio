from playwright.sync_api import Locator, Page, expect


class BasePage:
    """Base Page Object for EES Playwright E2E tests."""

    def __init__(self, page: Page, base_url: str) -> None:
        self.page = page
        self.base_url = base_url.rstrip("/")

    def goto(self, path: str = "/") -> None:
        target = f"{self.base_url}/{path.lstrip('/')}"
        self.page.goto(target)

    def expect_visible(self, locator: Locator) -> None:
        expect(locator).to_be_visible()
