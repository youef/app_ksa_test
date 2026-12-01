const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const source = fs.readFileSync(
  path.join(__dirname, '..', 'components', 'account', 'AccountCenter.tsx'),
  'utf8',
);

const componentStart = source.indexOf('function HubTabButton');
const componentEnd = source.indexOf('\nfunction Field', componentStart);
const component = componentStart >= 0 && componentEnd > componentStart
  ? source.slice(componentStart, componentEnd)
  : '';

test('account tabs expose a named, selected tab to assistive technology', () => {
  assert.ok(component, 'HubTabButton component should exist');
  assert.ok(component.includes('accessibilityRole="tab"'));
  assert.ok(component.includes('accessibilityLabel={label}'));
  assert.ok(component.includes('accessibilityHint={`يفتح قسم ${label}`}'));
  assert.ok(component.includes('accessibilityState={{ selected: active }}'));
});

test('account tabs meet the 48-point touch target and retain visible press feedback', () => {
  const tabStyle = source.split('\n').find(line => line.includes('tabButton: {')) || '';
  const pressedStyle = source.split('\n').find(line => line.includes('tabButtonPressed: {')) || '';
  const textStyle = source.split('\n').find(line => line.includes('tabButtonText: {')) || '';
  assert.ok(tabStyle.includes('minHeight: 48'));
  assert.ok(tabStyle.includes('paddingVertical: 4'));
  assert.ok(pressedStyle.includes('opacity: 0.82'));
  assert.ok(textStyle.includes('fontSize: 11.5'));
});
