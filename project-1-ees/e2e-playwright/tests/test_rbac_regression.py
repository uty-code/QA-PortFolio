import os
import re

import pytest
from playwright.sync_api import Page, expect

from pages.login_page import LoginPage

ACCESS_DENIED_TEXT = "해당 페이지에 접근할 권한이 없습니다."


@pytest.mark.rbac
def test_executive_blocked_from_my_evaluation(page: Page, ees_base_url: str) -> None:
    """[EES-RBAC-005 UI] 임원(1041)이 자가평가(/eval/my-evaluation) 직접 접근 시 차단 검증."""
    password = os.getenv("EES_USER_PASSWORD")
    assert password, ".env 파일에 EES_USER_PASSWORD를 설정해 주세요."

    login_page = LoginPage(page, ees_base_url)
    login_page.open()
    login_page.login("1041", password)
    expect(page).not_to_have_url(re.compile(r"/login"))

    page.goto(f"{ees_base_url}/eval/my-evaluation")
    expect(page.get_by_text(ACCESS_DENIED_TEXT)).to_be_visible()


@pytest.mark.rbac
@pytest.mark.xfail(
    reason="SCRUM-5 / BUG-001: 팀장(ROLE_MANAGER)이 /eval/periods에 차단 없이 접근 가능한 RBAC 결함"
)
def test_manager_blocked_from_eval_periods_regression(page: Page, ees_base_url: str) -> None:
    """[EES-RBAC-002 회귀] 팀장(1001)의 /eval/periods 직접 접근 차단 회귀 검증."""
    password = os.getenv("EES_USER_PASSWORD")
    assert password, ".env 파일에 EES_USER_PASSWORD를 설정해 주세요."

    login_page = LoginPage(page, ees_base_url)
    login_page.open()
    login_page.login("1001", password)
    expect(page).not_to_have_url(re.compile(r"/login"))

    page.goto(f"{ees_base_url}/eval/periods")
    expect(page.get_by_text(ACCESS_DENIED_TEXT)).to_be_visible()