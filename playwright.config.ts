import { defineConfig, devices } from '@playwright/test';
import path from 'node:path';

const baseURL = process.env.ACCEPTANCE_BASE_URL || 'http://127.0.0.1:4173';
const evidenceDir = process.env.ACCEPTANCE_EVIDENCE_DIR || path.resolve('test-results/evidence');
const useExternalServer = Boolean(process.env.ACCEPTANCE_BASE_URL);

export default defineConfig({
  testDir: './tests/e2e',
  fullyParallel: false,
  forbidOnly: Boolean(process.env.CI),
  retries: 0,
  workers: 1,
  outputDir: path.join(evidenceDir, 'artifacts'),
  reporter: [
    ['list'],
    ['json', { outputFile: path.join(evidenceDir, 'playwright-results.json') }],
  ],
  use: {
    baseURL,
    viewport: { width: 390, height: 844 },
    video: 'on',
    trace: 'on',
    screenshot: 'only-on-failure',
    actionTimeout: 15_000,
    navigationTimeout: 30_000,
  },
  projects: [
    {
      name: 'chromium',
      use: {
        ...devices['Desktop Chrome'],
        viewport: { width: 390, height: 844 },
        ...(process.env.PLAYWRIGHT_CHANNEL ? { channel: process.env.PLAYWRIGHT_CHANNEL } : {}),
      },
    },
  ],
  ...(useExternalServer
    ? {}
    : {
        webServer: {
          command: 'pnpm run preview',
          url: baseURL,
          reuseExistingServer: !process.env.CI,
          timeout: 30_000,
        },
      }),
});
