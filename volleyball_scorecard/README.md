# volleyball_scorecard

## Optional player rotation

On the live scoring page after the opening toss, choose player rotation or
continue with scoring only. Team headings follow the toss-assigned court sides.
Rotation uses six unique jersey numbers per team (P1 through P6), with a new
lineup confirmed for every set. The receiving winner rotates clockwise; the
serving winner stays in order. Changing court ends only mirrors the display.
Point undo restores the corresponding rotation and serving team.

The Rotation court button supports regular substitutions: six per team per set,
one exit and return for a starter, and one entry for their paired substitute.
Multiple players can change in one request. Another request by that team needs
a completed rally. Number correction is for typing mistakes only. Undo later
lineup changes before undoing an earlier point. Libero replacements, exceptional
substitutions, player registration and referee sanctions are not tracked.

Drafts, scorecards and backups preserve lineups, rally order and substitution
requests. Older records without rotation remain usable. These rules follow
the [FIVB 2025–2028 rules](https://www.fivb.com/wp-content/uploads/2025/01/FIVB-Volleyball_Rules2025_2028-EN-v05.pdf),
especially 7.6, 15.1, 15.2, 15.6 and 18.2.2.

Browser checks in `tool/test_offline.cjs` cover a full offline Chromium process
restart. Windows Playwright WebKit uses a temporary context and fails offline
navigation after its last controlled app page closes, despite the cache being
present. Its new-page test therefore retains a controlled page until navigation
completes. WebKit rotation, offline refresh and storage checks do not certify
an iPhone cold launch; check that separately on a real iPhone before release.

## Web development with persistent match history

Run:

```powershell
flutter run -d web-server --web-hostname localhost --web-port 8080
```

Open http://localhost:8080 in your normal Chrome window (not Incognito).
Use the same browser profile and address each time. The VS Code launch option
"VolleyFlow Web — persistent history" starts this server as well.

The default `flutter run -d chrome` launch uses a temporary browser profile and
can assign a new port. Local match history from one of those runs may not appear
in another run. Changing from localhost to 127.0.0.1 also changes the storage
origin. Existing history is not automatically transferred between profiles or
origins; this launch configuration does not recover older records.

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
