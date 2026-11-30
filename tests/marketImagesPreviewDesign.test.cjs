const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');

const source = fs.readFileSync(require.resolve('../components/market/MarketComposer.tsx'), 'utf8');

test('market image tiles replace failed local previews with a themed fallback', () => {
  assert.match(source, /function MarketImageTile[\s\S]*?const \[failed, setFailed\] = useState\(false\)/);
  assert.match(source, /onError=\{\(\) => setFailed\(true\)\}/);
  assert.match(source, /failed[\s\S]*?ImageOff[\s\S]*?تعذر تحميل المعاينة/);
  assert.match(source, /backgroundColor: c\.soft/);
});

test('image preview and fallback keep an Arabic accessible description', () => {
  assert.ok(source.includes('accessibilityLabel={\`معاينة صورة العرض \${index + 1}\`}'));
  assert.match(source, /<Text accessibilityRole="text"[\s\S]*?تعذر تحميل المعاينة/);
});

test('failed previews preserve remove and cover selection actions', () => {
  assert.ok(source.includes('accessibilityLabel={\`إزالة الصورة \${index + 1}\`}'));
  assert.ok(source.includes('accessibilityLabel={\`جعل الصورة \${index + 1} غلافًا\`}'));
  assert.ok(source.includes('onPress={onRemove}'));
  assert.ok(source.includes('onPress={onMakeCover}'));
  assert.ok(source.includes('key={image.uri}'));
});

test('image tile dimensions remain unchanged and no animation is introduced', () => {
  assert.match(source, /photo: \{ width: 140, height: 155/);
  assert.doesNotMatch(source, /MarketImageTile[\s\S]{0,1800}Animated\./);
});
