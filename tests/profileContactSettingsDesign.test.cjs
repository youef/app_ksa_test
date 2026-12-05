const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const source = fs.readFileSync(path.resolve(__dirname, '../components/profile/ProfileContactSettings.tsx'), 'utf8');

test('initial contact load uses a labelled, polite content skeleton', () => {
  assert.match(source, /testID="profile-contact-settings-skeleton"/);
  assert.match(source, /accessibilityRole="progressbar" accessibilityLabel="تحميل إعدادات التواصل" accessibilityLiveRegion="polite"/);
  assert.match(source, /styles\.skeletonInput/);
  assert.match(source, /styles\.skeletonPrivacy/);
  assert.match(source, /styles\.skeletonActions/);
});

test('skeleton stays static and respects reduced-motion preferences by adding no animation', () => {
  assert.doesNotMatch(source, /Animated\.(?:View|Value|timing)|useAnimatedStyle|withRepeat|shimmer/i);
  assert.match(source, /skeletonLine: \{ height: 9, borderRadius: 99 \}/);
});

test('initial read failure has a dedicated recovery panel and labelled retry action', () => {
  assert.match(source, /\) : !loaded \? \(\s*<View testID="profile-contact-settings-error" accessibilityLiveRegion="polite"/);
  assert.match(source, /تعذر تحميل إعدادات التواصل/);
  assert.match(source, /accessibilityRole="button" accessibilityLabel="إعادة تحميل إعدادات التواصل"/);
  assert.match(source, /onPress=\{\(\) => void load\(\)\}/);
});

test('the editable form is rendered only after the contact read succeeds', () => {
  assert.match(source, /\) : \(\s*<>\s*<TextInput accessibilityLabel="رقم التواصل"/);
  assert.match(source, /{!!error && <Text accessibilityRole="alert"/);
});

test('RTL layout, touch targets, and existing save/privacy contracts remain intact', () => {
  assert.match(source, /row: \{ flexDirection: 'row-reverse'/);
  assert.match(source, /button: \{ minHeight: 44/);
  assert.match(source, /retryButton: \{ minHeight: 44/);
  assert.match(source, /saveProfileContact\(userId/);
  assert.match(source, /disabled=\{busy \|\| !dirty \|\| !!validation\}/);
  assert.match(source, /Switch accessibilityLabel="إظهار رقم التواصل"/);
});
