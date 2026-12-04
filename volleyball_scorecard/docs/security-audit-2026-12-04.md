# VolleyFlow review — 4 December 2026

## Scope

Local source review, Flutter automated tests, package advisory lookup, built APK
signature and permission inspection, download scripts and static web artifacts.
This is not a penetration-test certification. No public deployment URL, physical
Android device or iPhone session was available for live HTTPS/offline validation.

## Validation results

- Static analysis: no issues.
- Complete Flutter suite: 58 tests passed after corrections.
- Icon packaging: approved image generated successfully at launcher/favicon sizes.
- JavaScript download and install-detection checks passed; local packaged APK
  endpoint served binary content with HTTP 200 before the final rebuild.
- Chrome security-test execution stalled while loading the test harness and was
  stopped. Browser-runtime test completion is not claimed.

## Confirmed findings and corrections

- Untrusted backups accepted a null toss winner in toss-stage drafts, unknown
  draft stages, case-equivalent teams, inconsistent sets won, unsupported toss
  choices, oversized timeout text and duplicate draft set numbers. Added input
  checks and regression cases. Invalid data is rejected before storage writes.
- Tournament IDs and slot IDs now have bounded lengths. Imported fixture date
  keys must identify a valid round/match in that bracket.
- Team and match list writes now verify their stored contents, allowing restore
  rollback to catch silently dropped writes as well as thrown exceptions.
- Android cleartext traffic is explicitly disabled in the main manifest.
- Added web/_headers for static hosts that support that convention: nosniff,
  frame denial, referrer policy, camera/microphone/location restrictions and
  limited CSP directives. This file does not enforce headers on every host;
  inspect the actual response headers after deployment. HTTPS/HSTS and server
  TLS configuration remain deployment responsibilities.
- No embedded private key or obvious API-token patterns were found in the
  reviewed app source. External email opens a fixed mailto URI; imported names
  are displayed as Flutter text, not interpreted as HTML or shell commands.

## Dependency check

Google OSV querybatch checked all 62 locked hosted Pub package versions. It
returned no reported advisories for those exact versions on this date. This does
not cover every transitive Android Maven library, OS issue or unpublished bug.
Package update availability alone is not evidence of a vulnerability.
Machine-readable results are in work/osv-audit.json.

## Release limitations still requiring attention

- The APK is signed with the Android development certificate. A private release
  signing key is required before public distribution; this audit did not create
  or rotate signing credentials. Retain the chosen key for future updates.
- The application ID is still com.example.volleyball_scorecard.
- Local SharedPreferences records and exported backups are plaintext, not
  encrypted. Backup files can be edited; schema checks are not authentication
  or proof that a result is genuine. Keep exports private when needed.
- Storage read-back checks are not atomic transactions or a guarantee of disk
  persistence after power loss. Multi-key restore has best-effort rollback.
- Tournament live-score integration and automatic winner advancement remain
  unfinished. The random draw's add-team/bye fairness gaps remain as previously
  reported; the audit does not certify draw fairness.
- Browser detection cannot prove an APK was installed. The Install shortcut
  records a requested download; users may cancel it afterward.
- Native Android permissions inspected before the final rebuild included only
  the app-scoped non-exported receiver permission. The exported launcher is
  expected; the Android profile receiver is protected by android.permission.DUMP.

## Icon assets

The approved volleyball-and-scoreboard image is preserved as
assets/branding/volleyflow-approved.png. tool/generate_app_icons.dart produces
header, launcher, adaptive, maskable, Apple Home Screen and favicon sizes.
No public hosting or store submission was performed.
