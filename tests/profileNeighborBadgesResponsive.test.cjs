const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const source = fs.readFileSync(
  path.join(__dirname, '..', 'components', 'profile', 'NeighborBadgesCard.tsx'),
  'utf8',
);

const styles = source.slice(source.indexOf('const styles = StyleSheet.create'));

test('neighbor reputation and badges can wrap instead of compressing horizontally', () => {
  assert.match(styles, /karmaRow:\s*\{[^}]*flexDirection:\s*'row-reverse'[^}]*flexWrap:\s*'wrap'/s);
  assert.match(styles, /badgesCol:\s*\{[^}]*minWidth:\s*132/);
  assert.match(styles, /karmaBox:\s*\{[^}]*flexGrow:\s*1[^}]*flexBasis:\s*105/s);
  assert.match(styles, /badgesWrap:\s*\{[^}]*flexWrap:\s*'wrap'/s);
});

test('responsive layout change leaves verification flow and RTL direction intact', () => {
  assert.match(source, /from '@/lib\/deviceLocation'/);
  assert.match(source, /is_verified_neighbor:\s*true/);
  assert.match(styles, /karmaRow:\s*\{[^}]*flexDirection:\s*'row-reverse'/);
  assert.match(styles, /badgesWrap:\s*\{[^}]*flexDirection:\s*'row-reverse'/);
});
