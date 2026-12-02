const test = require('node:test'), assert = require('node:assert/strict'), fs = require('node:fs');
const screen = fs.readFileSync(require.resolve('../app/market-cart.tsx'), 'utf8');

test('empty cart is shown only after a successful load', () => {
  assert.ok(screen.includes('{!loading&&!error&&!orders.length&&!lines.length&&<View'));
  assert.ok(screen.includes('سلتك فارغة'));
});

test('a failed cart load remains an announced, retryable error state', () => {
  const start = screen.indexOf('{!!error&&<View accessibilityRole="alert"');
  const end = screen.indexOf('{!!notice&&', start);
  assert.ok(start >= 0 && end > start, 'expected a dedicated cart error notice');
  const errorState = screen.slice(start, end);
  assert.ok(errorState.includes('accessibilityRole="alert"'));
  assert.ok(errorState.includes('onPress={()=>void load()}'));
  assert.ok(errorState.includes('تحديث السلة'));
});
