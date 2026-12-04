const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');

const source = fs.readFileSync('app/product-orders.tsx', 'utf8');

test('market order audience tabs provide 48pt minimum touch targets', () => {
  assert.match(source, /tab:\{flex:1,minWidth:0,minHeight:48,/);
});

test('market order tabs announce their purpose and current order count', () => {
  assert.match(source, /accessibilityLabel=\{'مشترياتي، '\+digit\(outgoing\.length\)\+' طلب'\}/);
  assert.match(source, /accessibilityHint="عرض الطلبات التي اشتريتها"/);
  assert.match(source, /accessibilityLabel=\{'طلبات العملاء، '\+digit\(incoming\.length\)\+' طلب'\}/);
  assert.match(source, /accessibilityHint="عرض الطلبات الواردة من العملاء"/);
  assert.equal((source.match(/accessibilityRole="tab"/g) || []).length, 2);
});
