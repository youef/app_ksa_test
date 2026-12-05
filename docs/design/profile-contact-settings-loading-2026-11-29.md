# Profile contact settings loading & recovery — 2026-11-29

## Baseline and conflict check
- Repository: `youef/app_ksa_test`; base branch: `main`; base commit: `562e97be6eb21c9e3067fa928443cf571de4391a`.
- Current component before this batch: `components/profile/ProfileContactSettings.tsx` (blob `73fad604f0d2de6cf072bb795a1f8060c39c945c`).
- Checked all 51 open pull requests. Existing profile work includes #99 (shared header), #100 (activity tabs), #101 (customization studio), #183 (identity selector), #188 (connections skeleton), and #190 (stories skeleton). None targets `ProfileContactSettings.tsx`; this batch stays isolated from those changes. Market PRs #189 and #191 are left untouched.
- Existing `tests/profileContact.test.cjs` covers phone normalization, persistence, visibility, and deletion; it did not cover this component's loading/error presentation.

## One concrete UX issue
- Before: the first read displayed only a spinner, leaving the settings card visually empty and causing a layout jump when the form appeared.
- Before: if the first read failed, the empty phone field and privacy switch still rendered alongside a retry action. Although saving was disabled while `loaded` was false, this could look like a genuinely empty saved state instead of a failed read.

## Detailed implementation plan
1. Keep the real title and helper copy visible, then replace the lone initial spinner with a static, content-shaped skeleton for the phone field, privacy row, and actions. Use existing theme tokens and RTL row order; no shimmer or animation is added, so reduced-motion users receive the same calm state.
2. Give an unsuccessful initial read a dedicated recovery panel: clear Arabic heading, the existing error detail, and a 44pt+ labelled retry action. Do not render editable-looking fields until the read succeeds.
3. Keep save/delete/visibility behavior, phone validation, and inline save errors unchanged. A save failure after a successful load remains an inline error within the form.
4. Expose loading and recovery states to assistive technology with a polite live region and a progress label; retain the existing card width and surrounding safe-area ownership.
5. Add focused source-contract regression tests and a path-scoped GitHub Actions workflow for TypeScript, Expo Web export, and focused contact tests.

## Scope
- Modify only `components/profile/ProfileContactSettings.tsx`.
- Add `tests/profileContactSettingsDesign.test.cjs`.
- Add `.github/workflows/profile-contact-settings-ux.yml`.
- No API/database, permission, navigation, account-data, marketplace, dependency, or production deployment changes.

## Before → after
- Loading: lone centered activity indicator below the persistent title/help copy → static skeleton for the phone field, privacy row, and actions.
- Initial read error: empty-looking controls plus retry → explicit failure panel with one clear retry action.
- Loaded form and all persistence semantics: unchanged.

## Implementation result
- Implemented the static theme-aware skeleton for the phone input, privacy row, and action row while keeping the real title and helper copy visible. It has a polite progress announcement and deliberately adds no shimmer or animation.
- Initial read failure now renders a separate recovery panel with a labelled 44pt+ retry action; phone input, visibility switch, and save/delete controls are not shown until the read succeeds.
- Save failures after a successful read remain inline; phone normalization, visibility, save, and deletion logic were preserved.
- Added five focused source-contract tests and a branch/path-scoped GitHub Actions workflow for TypeScript, Expo Web export, and the contact tests.

## Validation results
- **Passed:** `npm ci --ignore-scripts`.
- **Passed:** `npm run typecheck`.
- **Passed:** `npm run export:web`.
- **Passed:** `node --test tests/profileContact.test.cjs tests/profileContactSettingsDesign.test.cjs` (the focused UX workflow completed successfully).
- **Passed:** Marketplace integration safety full test suite.
- **Passed:** Inquiry discussion TypeScript job and its Web bundle export. Android JS bundle was still running and iOS JS bundle was pending at the last check; these are additional platform checks, not claimed as complete.
- **Passed:** Vercel deployment status for the branch. A separate Vercel commit context remained pending at the last check.
- **Passed:** 11 source-level contract assertions against the fetched branch file.
- Manual iPhone/Android/tablet layout review and VoiceOver/TalkBack QA were not performed in this connector run.

## Review and release gate
- Draft PR #192 remains open and mergeable; no human review is recorded yet.
- Do not merge or deploy until any remaining required checks complete and the requested review is performed.

## Next batch
Rotate to Market in the next run; re-check open PRs and choose one untouched market component before editing.
