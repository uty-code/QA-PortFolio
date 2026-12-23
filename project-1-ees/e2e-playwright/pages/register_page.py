from playwright.sync_api import Locator, Page

from pages.base_page import BasePage


class RegisterPage(BasePage):
    """EES 사원 등록 신청 화면(/register) Page Object."""

    def __init__(self, page: Page, base_url: str) -> None:
        super().__init__(page, base_url)
        self.name_input: Locator = page.locator("#name")
        self.email_input: Locator = page.locator("#email")
        self.phone_input: Locator = page.locator("#phone")
        self.dept_select: Locator = page.locator("#deptId")
        self.position_select: Locator = page.locator("#positionId")
        self.hire_date_input: Locator = page.locator("#hireDate")
        self.password_input: Locator = page.locator("#password")
        self.password_confirm_input: Locator = page.locator("#passwordConfirm")
        self.submit_button: Locator = page.locator("#btn-submit-register")
        # register.html의 에러 배너 클래스 (.alert-danger가 아니라 .alert.text-danger!)
        self.error_alert: Locator = page.locator(".alert.text-danger")

    def open(self) -> None:
        self.goto("/register")

    def bypass_html5_validation(self) -> None:
        """브라우저 HTML5 기본 검증을 끄고 서버 측 검증을 직접 테스트합니다."""
        self.page.eval_on_selector("#register-form", "form => form.noValidate = true")

    def fill_form(self, name: str, email: str, phone: str, password: str) -> None:
        self.name_input.fill(name)
        self.email_input.fill(email)
        self.phone_input.fill(phone)
        self.dept_select.select_option(index=1)
        self.position_select.select_option(index=1)
        self.hire_date_input.fill("2026-01-01")
        self.password_input.fill(password)
        self.password_confirm_input.fill(password)

    def submit(self) -> None:
        self.submit_button.click()