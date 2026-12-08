import fs from 'node:fs/promises';
import path from 'node:path';
import { expect, type Page } from '@playwright/test';

export interface CleanMonitor {
  assertClean: () => void;
}

export function attachCleanMonitor(page: Page): CleanMonitor {
  const pageErrors: string[] = [];
  const consoleErrors: string[] = [];
  const failedResponses: string[] = [];

  page.on('pageerror', (error) => {
    pageErrors.push(error.message);
  });

  page.on('console', (message) => {
    if (message.type() === 'error') {
      consoleErrors.push(message.text());
    }
  });

  page.on('response', (response) => {
    if (response.status() >= 400) {
      failedResponses.push(`${response.status()} ${response.url()}`);
    }
  });

  return {
    assertClean() {
      expect(pageErrors, `Unexpected page errors: ${pageErrors.join('; ')}`).toEqual([]);
      expect(consoleErrors, `Unexpected console errors: ${consoleErrors.join('; ')}`).toEqual([]);
      expect(failedResponses, `Unexpected HTTP >=400 responses: ${failedResponses.join('; ')}`).toEqual([]);
    },
  };
}

export async function captureEvidence(page: Page, caseId: string): Promise<string> {
  const phase = process.env.ACCEPTANCE_PHASE || 'dev';
  const evidenceDir = process.env.ACCEPTANCE_EVIDENCE_DIR || path.resolve('test-results/evidence');
  await fs.mkdir(evidenceDir, { recursive: true });
  const filePath = path.join(evidenceDir, `${caseId}-${phase}.png`);
  await page.screenshot({ path: filePath, fullPage: true });
  return filePath;
}
