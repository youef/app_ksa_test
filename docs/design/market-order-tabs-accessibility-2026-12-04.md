# Market order tabs: touch target and screen-reader clarity

## Scope
One UX improvement in `app/product-orders.tsx`: make the two audience tabs easier to activate and more descriptive to assistive technology.

## Before
- The segmented tabs had a 46pt minimum height.
- Their tab role and selected state were exposed, but the accessible name did not include the audience's order count and no hint described the destination.

## After
- Both tabs have a 48pt minimum height while retaining the existing RTL layout and responsive flex sizing.
- Screen readers receive a clear Arabic label with the current order count and a short hint for each destination.
- Selection behavior, filters, order data and navigation are unchanged.

## Validation
- Added `tests/marketOrderTabsA11y.test.cjs` to guard the minimum touch target and both tab labels/hints.
- CI runs the repository marketplace test suite; TypeScript and Expo Web export are also expected from the repository checks where configured.
- Manual device and screen-reader QA remains required before merge.

## Next batch
Profile UI, after rechecking open pull requests and selecting a distinct, non-overlapping issue.
