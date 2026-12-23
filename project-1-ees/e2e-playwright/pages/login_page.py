from playwright.sync_api import Locator, Page

from pages.base_page import BasePage


class LoginPage(BasePage):
    """EES 로그인 화면(/login) Page Object."""

    def __init__(self, page: Page, base_url: str) -> None:
        super().__init__(page, base_url)
        # 1순위 Locator: HTML <label for="..."> 텍스트로 찾기
        self.username_input: Locator = page.get_by_label("사원 번호")
        self.password_input: Locator = page.get_by_label("비밀번호")
        # 1순위 Locator: 역할(button) + 화면에 보이는 글자로 찾기
        self.submit_button: Locator = page.get_by_role("button", name="로그인하기")
        # 에러 배너 (role이 없는 일반 div라 CSS 클래스 사용)
        self.error_alert: Locator = page.locator(".alert-danger")

    def open(self) -> None:
        self.goto("/login")

    def login(self, username: str, password: str) -> None:
        self.username_input.fill(username)
        self.password_input.fill(password)
        self.submit_button.click()