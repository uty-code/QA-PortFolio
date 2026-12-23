from playwright.sync_api import Locator, Page

from pages.base_page import BasePage


class EvaluationPage(BasePage):
    """EES 나의 자가평가(/eval/my-evaluation) Page Object."""

    def __init__(self, page: Page, base_url: str) -> None:
        super().__init__(page, base_url)
        self.score_inputs: Locator = page.locator("input.score-input")
        self.peer_total_display: Locator = page.locator("#score-display-3")
        self.submit_button: Locator = page.get_by_role("button", name="자가평가 최종 제출")
        # 제출 후 목록(/eval/my-evaluation) 상단에 뜨는 초록 성공 배너
        self.success_alert: Locator = page.locator(".alert", has_text="자가평가가 성공적으로 제출되었습니다.")

    def open_wizard(self, mapping_id: int) -> None:
        self.goto(f"/eval/my-evaluation/wizard?mappingId={mapping_id}")

    def read_scores(self) -> list[str]:
        """현재 폼에 저장된 각 항목 점수를 순서대로 읽어옵니다 (원복용)."""
        values: list[str] = []
        for i in range(self.score_inputs.count()):
            raw = self.score_inputs.nth(i).input_value().strip()
            # 80.00 -> "80" (HTML5 number step="1" 호환)
            num = float(raw) if raw else 0.0
            values.append(str(int(num)) if num.is_integer() else raw)
        return values

    def fill_all_scores(self, score: int) -> None:
        """모든 평가 항목 점수 칸에 동일한 점수를 입력합니다."""
        for i in range(self.score_inputs.count()):
            self.score_inputs.nth(i).fill(str(score))

    def fill_scores_list(self, scores: list[str]) -> None:
        """원래 저장되어 있던 점수 목록을 그대로 다시 채웁니다."""
        for i, val in enumerate(scores):
            self.score_inputs.nth(i).fill(val)

    def submit(self) -> None:
        self.submit_button.click()