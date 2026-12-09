import { expect, test } from '@playwright/test';
import {
  attachCleanMonitor,
  bySemanticsId,
  captureEvidence,
  waitForFlutterApp,
} from '../helpers/acceptance';

test.describe('Issue #5: Conversational AI Coach (On-Device RAG / Guardrail / BYOK) & Flexible Weekly Plan', () => {
  test('A1: AI Coach answers nutrition question using user weight & local KB source and blocks off-topic stock query', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      await bySemanticsId(page, 'nav-tab-coach').click();
      await expect(bySemanticsId(page, 'page-title-coach')).toContainText('AI 私教');
      await expect(bySemanticsId(page, 'coach-mode-badge')).toContainText('本地兜底');

      const proteinChip = bySemanticsId(page, 'coach-quick-protein');
      await expect(proteinChip).toBeVisible();
      await proteinChip.click();

      const aiReply = bySemanticsId(page, 'coach-msg-ai').last();
      await expect(aiReply).toBeVisible();
      await expect(aiReply).toContainText('54.2 kg');
      await expect(aiReply).toContainText('本地知识库 · 营养 N-01');

      const stockChip = bySemanticsId(page, 'coach-quick-stock');
      await expect(stockChip).toBeVisible();
      await stockChip.click();

      const guardReply = bySemanticsId(page, 'coach-msg-guard').last();
      await expect(guardReply).toBeVisible();
      await expect(guardReply).toContainText('领域护栏 · 本地规则');
    } finally {
      await captureEvidence(page, 'A1');
    }

    monitor.assertClean();
  });

  test('A2: AI Coach generates weekly plan draft, swaps an exercise to same-muscle compliant alternative, and applies to Today', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      await bySemanticsId(page, 'nav-tab-coach').click();
      await expect(bySemanticsId(page, 'page-title-coach')).toContainText('AI 私教');

      const planChip = bySemanticsId(page, 'coach-quick-plan');
      await expect(planChip).toBeVisible();
      await planChip.click();

      const draftCard = bySemanticsId(page, 'coach-draft-card').last();
      await expect(draftCard).toBeVisible();

      const firstExerciseRow = bySemanticsId(page, 'coach-draft-ex-0-0').last();
      await expect(firstExerciseRow).toBeVisible();
      const beforeText = (await firstExerciseRow.textContent()) ?? '';
      expect(beforeText.trim().length).toBeGreaterThan(0);

      const firstSwapButton = bySemanticsId(page, 'coach-draft-swap-0-0').last();
      await firstSwapButton.scrollIntoViewIfNeeded();
      await firstSwapButton.click();

      const notice = bySemanticsId(page, 'coach-status-notice');
      await expect(notice).toBeVisible();
      await expect(notice).toContainText('已换为同肌群动作');

      const afterText = (await firstExerciseRow.textContent()) ?? '';
      expect(afterText).not.toEqual(beforeText);

      const applyButton = bySemanticsId(page, 'coach-draft-apply-button').last();
      await applyButton.scrollIntoViewIfNeeded();
      await applyButton.click();

      await expect(bySemanticsId(page, 'coach-draft-applied-badge').last()).toBeVisible();

      const goTodayButton = bySemanticsId(page, 'coach-draft-go-today-button').last();
      await goTodayButton.scrollIntoViewIfNeeded();
      await goTodayButton.click();

      await expect(bySemanticsId(page, 'today-hero-title')).toContainText('臀腿与核心');
      await expect(bySemanticsId(page, 'today-hero-exercises')).toBeVisible();
      await expect(bySemanticsId(page, 'today-schedule-feedback')).toContainText('已应用到本周排期');
    } finally {
      await captureEvidence(page, 'A2');
    }

    monitor.assertClean();
  });

  test('A3: Today flexible weekly strip moves another training day to today and postpones today to tomorrow', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      const fridayCell = bySemanticsId(page, 'today-week-day-4');
      await expect(fridayCell).toBeVisible();
      await fridayCell.click();

      await expect(bySemanticsId(page, 'today-hero-title')).toContainText('上肢轻力量');

      const moveToTodayButton = bySemanticsId(page, 'today-move-to-today-button');
      await expect(moveToTodayButton).toBeVisible();
      await moveToTodayButton.click();

      await expect(bySemanticsId(page, 'today-hero-title')).toContainText('上肢轻力量');
      await expect(bySemanticsId(page, 'today-schedule-feedback')).toContainText('已移到今天');

      const postponeButton = bySemanticsId(page, 'today-postpone-button');
      await expect(postponeButton).toBeVisible();
      await postponeButton.click();

      await expect(bySemanticsId(page, 'today-hero-title')).toContainText('让身体慢慢充电');
      await expect(bySemanticsId(page, 'today-schedule-feedback')).toContainText('已顺延到周四');

      await bySemanticsId(page, 'today-week-day-3').click();
      await expect(bySemanticsId(page, 'today-hero-title')).toContainText('上肢轻力量');
    } finally {
      await captureEvidence(page, 'A3');
    }

    monitor.assertClean();
  });

  test('A4: baseline regression probe verifies Exercises tab muscle filter and exercise detail sheet', async ({
    page,
  }) => {
    const monitor = attachCleanMonitor(page);

    try {
      await page.goto('/?fixture=fitness-starter@1');
      await waitForFlutterApp(page);

      await bySemanticsId(page, 'nav-tab-exercises').click();
      await expect(bySemanticsId(page, 'page-title-exercises')).toContainText('动作库');
      await expect(bySemanticsId(page, 'exercises-muscle-map')).toBeVisible();

      await bySemanticsId(page, 'exercises-filter-glutes').click();
      await expect(bySemanticsId(page, 'exercises-map-selection-label')).toContainText('臀');
      await expect(bySemanticsId(page, 'exercise-item-glute-bridge')).toBeVisible();

      await bySemanticsId(page, 'exercise-item-glute-bridge').click();
      await expect(bySemanticsId(page, 'exercise-detail-sheet')).toBeVisible();
      await expect(bySemanticsId(page, 'exercise-detail-title')).toContainText('臀桥');
      await expect(bySemanticsId(page, 'exercise-detail-steps')).toBeVisible();
    } finally {
      await captureEvidence(page, 'A4');
    }

    monitor.assertClean();
  });
});
