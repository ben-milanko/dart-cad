// Run with Node's test runner and Playwright. No network or store accounts needed.
const assert = require('node:assert/strict');
const { join } = require('node:path');
const { test } = require('node:test');
const { chromium } = require('playwright');

const site = join(__dirname, '../../site');
const publishedStores = {
  android: 'https://play.google.com/store/apps/details?id=dev.milanko.dartcad',
  windows: 'https://apps.microsoft.com/detail/9p7h4zjnw8zp',
};
const release = 'https://github.com/ben-milanko/dart-cad/releases/download/v0.2.0/DartCAD-0.2.0-';
const archives = [
  ['.dl-card[data-platform="macos"]', 'macOS.zip'],
  ['.dl-card[data-platform="linux"]', 'linux-x64.tar.gz'],
  ['.store-badge[data-platform="windows"]:not([data-store])', 'windows-x64-setup.exe'],
  ['.store-badge[data-platform="linux"]:not([data-store])', 'linux-x64.flatpak'],
];
const devices = [
  ['android', 'Linux armv8l', 'Android 15 Mobile', 5],
  ['ios', 'iPhone', 'iPhone OS 18 like Mac OS X', 5],
  ['ios', 'MacIntel', 'Macintosh Mac OS X', 5],
  ['macos', 'MacIntel', 'Macintosh Mac OS X', 0],
  ['windows', 'Win32', 'Windows NT 10.0', 0],
  ['linux', 'Linux x86_64', 'X11 Linux x86_64', 0],
  ['web', 'Linux x86_64', 'X11 CrOS', 0],
  ['web', 'Linux aarch64', 'X11 Linux', 0],
  ['web', '', 'Unknown', 0],
];

async function localSite(context) {
  await context.route('**/*', route => {
    const file = new URL(route.request().url()).pathname.slice(1) || 'index.html';
    if (!['site.js', 'site.css', 'index.html'].includes(file)) return route.abort();
    return route.fulfill({ path: join(site, file) });
  });
}

test('store cards and badges reflect availability without JavaScript', async t => {
  const browser = await chromium.launch({ executablePath: process.env.CHROME_BIN });
  t.after(() => browser.close());
  const page = await browser.newPage({ javaScriptEnabled: false });
  await localSite(page);
  await page.goto('https://dart-cad.com/');
  const list = page.locator('#otherDownloads[open]');
  for (const [platform, url] of Object.entries(publishedStores)) {
    const store = `[data-store][data-platform="${platform}"]`;
    for (const selector of ['.dl-card', '.store-badge']) {
      const link = list.locator(selector + store);
      assert.ok(await link.isVisible());
      assert.equal(await link.getAttribute('href'), url);
      assert.equal(await link.getAttribute('aria-disabled'), null);
      assert.equal(await link.getAttribute('data-soon'), null);
    }
    assert.equal(await list.locator(`.dl-card${store} .pill.go`).textContent(), 'Download');
  }
  const ios = list.locator('.dl-card[data-platform="ios"]');
  assert.ok(await ios.isVisible());
  assert.equal(await ios.getAttribute('href'), null);
  assert.equal(await ios.getAttribute('aria-disabled'), 'true');
  assert.equal(await ios.locator('.pill.soon').textContent(), 'Coming soon');
  const badge = list.locator('.store-badge[data-platform="ios"]');
  assert.equal(await badge.getAttribute('href'), null);
  assert.ok(await badge.isHidden());
});

test('select the device, keep a working action and let users choose another platform', async t => {
  const browser = await chromium.launch({ executablePath: process.env.CHROME_BIN });
  t.after(() => browser.close());
  const context = await browser.newContext({ reducedMotion: 'reduce' });
  await localSite(context);

  // Each run uses the current release configuration, including pending stores.
  for (const [os, platform, userAgent, maxTouchPoints] of devices) {
    const page = await context.newPage();
    if (maxTouchPoints) await page.setViewportSize({ width: 390, height: 844 });
    const errors = [];
    page.on('pageerror', e => errors.push(e.message));
    await page.addInitScript(nav => {
      for (const [name, value] of Object.entries(nav)) {
        Object.defineProperty(navigator, name, { value });
      }
    }, { platform, userAgent, maxTouchPoints, userAgentData: null });
    await page.goto('https://dart-cad.com/');
    const panel = page.locator('#recommendedDownloads');
    const card = panel.locator('.dl-card');
    assert.equal(await card.getAttribute('data-platform'), os);
    if (publishedStores[os]) {
      assert.equal(await card.getAttribute('href'), publishedStores[os]);
      assert.ok(await panel.locator('.store-badge[data-store]').isVisible());
    }
    if (!await card.getAttribute('href')) {
      assert.equal(await card.getAttribute('aria-disabled'), 'true');
      assert.ok(await panel.locator('a[href="https://app.dart-cad.com"]').isVisible());
    }
    assert.equal(await page.locator('#otherDownloads[open]').count(), 0);
    await page.locator('#otherDownloads summary').press('Enter');
    assert.equal(await page.locator('#download .dl-card:visible').count(), 6);
    for (const [selector, file] of archives) {
      const archive = page.locator(`#download ${selector}`);
      assert.equal(await archive.getAttribute('href'), release + file);
      assert.ok(await archive.isVisible());
    }
    for (const [platform, url] of Object.entries(publishedStores)) {
      for (const selector of ['.dl-card', '.store-badge[data-store]']) {
        const link = page.locator(`#download ${selector}[data-platform="${platform}"]`);
        assert.equal(await link.getAttribute('href'), url);
        assert.equal(await link.getAttribute('aria-disabled'), null);
        assert.ok(await link.isVisible());
      }
    }
    for (const badge of await page.locator('.store-badge').all()) {
      const active = Boolean(await badge.getAttribute('href'));
      assert.equal(await badge.isVisible(), active);
      const matches = await badge.getAttribute('data-platform') === os;
      assert.equal(await badge.evaluate(el => !!el.closest('#recommendedDownloads')), active && matches);
    }
    assert.deepEqual(errors, []);
    await page.close();
  }
});
