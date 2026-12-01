const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const source = fs.readFileSync(
  path.join(__dirname, '..', 'components', 'account', 'AccountCenter.tsx'),
  'utf8',
);

const component = source.match(/function HubTabButton[\\s\\S]*?\\n}\\n\\nfunction Field/)?.[0] || '';

test('account tabs expose a named, selected tab to assistive technology', () => {
  assert.ok(component, 'HubTabButton component should exist');
  assert.match(component, /accessibilityRole="tab"/);
  assert.match(component, /accessibilityLabel=\\{label\\}/);
  assert.ok(component.includes('accessibilityHint={`يفتح قسم ${label}`}'));
  assert.match(component, /accessibilityState=\\{\\{ selected: active \\}\\}/);
});

test('account tabs meet the 48-point touch target and retain visible press feedback', () => {
  const tabStyle = source.match(/^\\s*tabButton: \\{([^}]+)\\},/m)?.[1] || '';
  const pressedStyle = source.match(/^\\s*tabButtonPressed: \\{([^}]+)\\},/m)?.[1] || '';
  const textStyle = source.match(/^\\s*tabButtonText: \\{([^}]+)\\},/m)?.[1] || '';
  assert.match(tabStyle, /minHeight: 48/);
  assert.match(tabStyle, /paddingVertical: 4/);
  assert.match(pressedStyle, /opacity: 0\\.82/);
  assert.match(textStyle, /fontSize: 11\\.5/);
});
