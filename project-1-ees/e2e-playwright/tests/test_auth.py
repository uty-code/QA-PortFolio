import re

import pytest
from playwright.sync_api import Page, expect

from conftest import require_env
from pages.login_page import LoginPage


@pytest.mark.smoke
@pytest.mark.parametrize(
    "role, emp_id, expected_heading",
    [
        ("ADMIN", "1000", "시스템 대시보드"),
        ("EXECUTIVE", "1041", "시스템 대시보드"),
        ("MANAGER", "1001", "시스템 대시보드"),
        pytest.param(
            "USER",
            "1011",
            "나의 대시보드",
            marks=pytest.mark.xfail(
                reason="SCRUM-11 / BUG-007: dashboard_emp.html의 history.period_name 오타로 일반 사원 대시보드 500 발생",
                raises=AssertionError,
            ),
        ),
    ],
)
def test_login_all_roles_success(
    page: Page,
    ees_base_url: str,
    role: str,
    emp_id: str,
    expected_heading: str,
) -> None:
    """[EES-AUTH-001] 4종 역할 정상 로그인 및 권한별 대시보드 진입 검증."""
    env_key = "EES_ADMIN_PASSWORD" if role == "ADMIN" else "EES_USER_PASSWORD"
    password = require_env(env_key)

    login_page = LoginPage(page, ees_base_url)
    login_page.open()
    login_page.login(emp_id, password)

    # 1. /login 페이지에서 벗어났는지 확인
    expect(page).not_to_have_url(re.compile(r"/login"))
    # 2. 역할에 맞는 대시보드 제목(<h1>)이 보이는지 확인 (Auto-waiting)
    expect(page.get_by_role("heading", name=expected_heading)).to_be_visible()


@pytest.mark.smoke
def test_login_invalid_password_shows_error(page: Page, ees_base_url: str) -> None:
    """[EES-AUTH-002 UI] 오답 비밀번호 입력 시 오류 안내 노출 검증."""
    login_page = LoginPage(page, ees_base_url)
    login_page.open()
    login_page.login("1011", "wrong-password-9999")

    expect(page).to_have_url(re.compile(r"/login\?error=invalid"))
    expect(login_page.error_alert).to_be_visible()
    expect(login_page.error_alert).to_contain_text("아이디 또는 비밀번호가 올바르지 않습니다.")