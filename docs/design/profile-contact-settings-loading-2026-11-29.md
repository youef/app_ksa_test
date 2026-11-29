# Profile contact settings loading & recovery — 2026-11-29

## Baseline and conflict check
- Repository: `youef/app_ksa_test`; base branch: `main`; base commit: `562e97be6eb21c9e3067fa928443cf571de4391a`.
- Current component: `components/profile/ProfileContactSettings.tsx` (blob `73fad604f0d2de6cf072bb795a1f8060c39c945c`).
- Checked all 51 open pull requests. Existing profile work includes #99 (shared header), #100 (activity tabs), #101 (customization studio), #183 (identity selector), #188 (connections skeleton), and #190 (stories skeleton). None targets `ProfileContactSettings.tsx`; this batch stays isolated from those changes. Market PRs #189 and #191 are also left untouched.
- Existing `tests/profileContact.test.cjs` covers phone normalization, persistence, visibility, and deletion; it does not cover this component's loading/error presentation.

## One concrete UX issue
- Before: the first read displays only a spinner, leaving the settings card visually empty and causing a layout jump when the form appears.
- Before: if the first read fails, the empty phone field and privacy switch still render alongside a retry action. Although saving is disabled while `loaded` is false, this can look like a genuinely empty saved state instead of a failed read.

## Detailed implementation plan
1. Replace the lone initial spinner with a static, content-shaped skeleton for the title, helper copy, phone field, privacy row, and actions. Use existing theme tokens and RTL row order; no shimmer or animation is added, so reduced-motion users receive the same calm state.
2. Give an unsuccessful initial read a dedicated recovery panel: clear Arabic heading, the existing error detail, and a 44pt+ labelled retry action. Do not render editable-looking fields until the read succeeds.
3. Keep save/delete/visibility behavior, phone validation, and inline save errors unchanged. A save failure after a successful load remains an inline error within the form.
4. Expose the loading and recovery states to assistive technology with a polite live region and a progress label; retain the existing card width and surrounding safe-area ownership.
5. Add focused source-contract regression tests and a path-scoped GitHub Actions workflow for TypeScript, Expo Web export, and the focused contact tests.

## Scope
- Modify only `components/profile/ProfileContactSettings.tsx`.
- Add `tests/profileContactSettingsDesign.test.cjs`.
- Add `.github/workflows/profile-contact-settings-ux.yml`.
- Record this plan and the actual result in this document.
- No API/database, permission, navigation, account-data, marketplace, dependency, or production deployment changes.

## Acceptance criteria
- Initial loading shows a stable static skeleton, not a lone spinner.
- Initial read failure shows a distinct retry state and does not expose an empty form.
- Save errors after a successful load remain visible and retryable.
- All actions retain RTL layout and at least 44pt touch height.
- No new motion; colors come from the active theme.
- Existing contact persistence and privacy tests continue to pass.

## Validation plan
- Run `node --test tests/profileContact.test.cjs tests/profileContactSettingsDesign.test.cjs`.
- Run `npm run typecheck` and `npm run export:web` in GitHub Actions on the draft PR.
- Inspect CI status and review feedback before any merge. Manual VoiceOver/TalkBack and real-device layout review remain separate QA gates.

## Before → after
- Loading: lone centered activity indicator → static skeleton matching the eventual form structure.
- Initial read error: empty-looking controls plus retry → explicit failure panel with one clear retry action.
- Loaded form and all persistence semantics: unchanged.

## Implementation result
Pending source changes and CI.

## Next batch
Rotate to Market in the next run; re-check open PRs and choose a single untouched market component before editing.
