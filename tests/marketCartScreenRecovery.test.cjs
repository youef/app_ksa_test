const test = require('node:test'), assert = require('node:assert/strict'), fs = require('node:fs');
const screen = fs.readFileSync(require.resolve('../app/market-cart.tsx'), 'utf8');

test('empty cart is shown only after a successful load', () => {
  assert.match(screen, /\\{!loading&&!error&&!orders\\.length&&!lines\\.length&&<View/u);
  assert.match(screen, /سلتك فارغة/u);
});

test('a failed cart load remains an announced, retryable error state', () => {
  const start = screen.indexOf('{!!error&&<View accessibilityRole="alert"');
  const end = screen.indexOf('{!!notice&&', start);
  assert.ok(start >= 0 && end > start, 'expected a dedicated cart error notice');
  const errorState = screen.slice(start, end);
  assert.match(errorState, /accessibilityRole="alert"/u);
  assert.match(errorState, /onPress=\\{\\(\\)=>void load\\(\\)\\}/u);
  assert.match(errorState, /تحديث السلة/u);
});
