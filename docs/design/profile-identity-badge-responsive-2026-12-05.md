# Profile identity badge — long-label layout

## Before

The identity pill sized itself from its label and had no parent-width constraint. Longer Arabic labels (for example, verified business identities) could push the pill beyond a narrow profile column.

## After

- The pill is constrained to the available parent width and may shrink.
- The label can shrink and wrap within the pill rather than forcing horizontal overflow.
- RTL icon/text order, semantic label, colors, and verification logic are unchanged.

## Validation

- Added a focused Node regression test covering width constraint, shrink behavior, and RTL direction.
- Run: `node --test tests/profileIdentityBadgeResponsive.test.cjs`.
- Full TypeScript and Expo Web checks are delegated to the PR workflow; no local dependency install or device preview was available in this run.

## Next batch

Return to the neighborhood market and inspect the currently open market PRs before choosing one isolated visual fix.
