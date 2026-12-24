import re

import pytest
from playwright.sync_api import Page, expect

from conftest import require_env
from pages.evaluation_page import EvaluationPage
from pages.login_page import LoginPage

TARGET_MAPPING_ID = 641  # 팀장(1001, 김철수) 자가평가 매핑


@pytest.mark.regression
@pytest.mark.parametrize(
    "tc_id, test_score, expected_display",
    [
        ("EES-EVAL-001", 80, "80.0"),   # 정상 점수 (EP)
        ("EES-EVAL-002", 0, "0.0"),     # 최소 경계값 (BVA)
        ("EES-EVAL-002", 100, "100.0"), # 최대 경계값 (BVA)
    ],
)
def test_my_evaluation_submit_valid_and_boundary_scores(
    page: Page,
    ees_base_url: str,
    tc_id: str,
    test_score: int,
    expected_display: str,
) -> None:
    """[EES-EVAL-001 / 002] 정상(80)·경계값(0/100) 점수 제출 및 DB 반영·자동 원복 검증."""
    password = require_env("EES_USER_PASSWORD")

    # 1. 팀장(1001) 로그인
    login_page = LoginPage(page, ees_base_url)
    login_page.open()
    login_page.login("1001", password)
    expect(page).not_to_have_url(re.compile(r"/login"))

    # 2. 자가평가 폼 진입 & 원래 점수 백업
    eval_page = EvaluationPage(page, ees_base_url)
    eval_page.open_wizard(TARGET_MAPPING_ID)
    expect(eval_page.submit_button).to_be_visible()
    original_scores = eval_page.read_scores()

    try:
        # 3. 테스트 점수 입력 및 최종 제출
        eval_page.fill_all_scores(test_score)
        expect(eval_page.peer_total_display).to_have_text(expected_display)
        eval_page.submit()

        # 4. 목록 리다이렉트 & 성공 배너 확인
        expect(page).to_have_url(re.compile(r"/eval/my-evaluation$"))
        expect(eval_page.success_alert).to_be_visible()

        # 5. 재진입해서 DB에 실제로 반영되었는지 교차 확인
        eval_page.open_wizard(TARGET_MAPPING_ID)
        expect(eval_page.peer_total_display).to_have_text(expected_display)
    finally:
        # 6. 테스트 성공/실패 여부와 무관하게 원래 점수 복원!
        eval_page.open_wizard(TARGET_MAPPING_ID)
        expect(eval_page.submit_button).to_be_visible()
        eval_page.fill_scores_list(original_scores)
        eval_page.submit()
        expect(eval_page.success_alert).to_be_visible()