import fs from 'node:fs/promises';
import path from 'node:path';
import { expect, type Locator, type Page } from '@playwright/test';

export interface CleanMonitor {
  assertClean: () => void;
}

const STATIC_ASSET_EXT_RE =
  /\.(css|gif|ico|jpe?g|js|json|mjs|otf|png|svg|ttf|wasm|webp|woff2?)$/i;

function isStaticAssetUrl(rawUrl: string): boolean {
  try {
    const pathname = new URL(rawUrl).pathname;
    return (
      pathname.startsWith('/assets/') ||
      pathname.startsWith('/canvaskit/') ||
      pathname.startsWith('/icons/') ||
      STATIC_ASSET_EXT_RE.test(pathname)
    );
  } catch {
    return false;
  }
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
    const status = response.status();
    const url = response.url();
    if (status >= 400) {
      failedResponses.push(`${status} ${url}`);
      return;
    }
    if (isStaticAssetUrl(url)) {
      const contentType = (response.headers()['content-type'] || '').toLowerCase();
      if (contentType.includes('text/html')) {
        failedResponses.push(`HTML fallback for static asset (${status}): ${url}`);
      }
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

export function bySemanticsId(page: Page, identifier: string): Locator {
  return page.locator(`[flt-semantics-identifier="${identifier}"]`);
}

export async function waitForFlutterApp(page: Page): Promise<void> {
  await expect(bySemanticsId(page, 'app-title')).toBeVisible({ timeout: 20_000 });
  await page.waitForLoadState('networkidle').catch(() => {});
  await page.evaluate(async () => {
    await document.fonts.ready;
    await new Promise<void>((resolve) => {
      requestAnimationFrame(() => requestAnimationFrame(() => resolve()));
    });
  });
}

export async function captureEvidence(page: Page, caseId: string): Promise<string> {
  const phase = process.env.ACCEPTANCE_PHASE || 'dev';
  const evidenceDir = process.env.ACCEPTANCE_EVIDENCE_DIR || path.resolve('test-results/evidence');
  await fs.mkdir(evidenceDir, { recursive: true });
  await page.waitForLoadState('networkidle', { timeout: 5_000 }).catch(() => {});
  await page
    .evaluate(async () => {
      await document.fonts.ready;
      await new Promise<void>((resolve) => {
        requestAnimationFrame(() => requestAnimationFrame(() => resolve()));
      });
    })
    .catch(() => {});
  const filePath = path.join(evidenceDir, `${caseId}-${phase}.png`);
  await page.screenshot({ path: filePath, fullPage: true });
  return filePath;
}
