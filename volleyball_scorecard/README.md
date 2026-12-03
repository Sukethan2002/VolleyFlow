# volleyball_scorecard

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
