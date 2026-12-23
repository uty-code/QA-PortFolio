import re

import pytest
from playwright.sync_api import Page, expect

from pages.register_page import RegisterPage


@pytest.mark.regression
@pytest.mark.parametrize(
    "case_name, email, phone, expected_error",
    [
        ("invalid_phone", "qa-test@company.com", "02-1234-5678", "전화번호 양식이 올바르지 않습니다."),
        ("invalid_email", "invalid-email", "010-1111-2222", "이메일 양식이 올바르지 않습니다."),
    ],
)
def test_register_server_validation_rejects_invalid_format(
    page: Page,
    ees_base_url: str,
    case_name: str,
    email: str,
    phone: str,
    expected_error: str,
) -> None:
    """[EES-AUTH-003] 잘못된 전화번호·이메일 형식에 대한 서버 정규식 차단 검증."""
    register_page = RegisterPage(page, ees_base_url)
    register_page.open()
    register_page.bypass_html5_validation()
    register_page.fill_form(
        name="QA검증테스터",
        email=email,
        phone=phone,
        password="ValidPassword1!",
    )
    register_page.submit()

    expect(page).to_have_url(re.compile(r"/register"))
    expect(register_page.error_alert).to_be_visible()
    expect(register_page.error_alert).to_contain_text(expected_error)