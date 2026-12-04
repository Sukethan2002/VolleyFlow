# Installing VolleyFlow

The header's Install button beside Settings provides the Android APK download
and iPhone instructions. Tapping Android starts the download and displays
installation steps. Tapping iPhone expands extra Safari help. Settings contains
Backup & Restore, an offline How to use guide, and the developer contact above
the copyright footer. Tap the email to open a mail app or long-press to copy it.

On the website, a download icon beside Settings opens these same options in a
scrollable frosted menu. It is hidden in native builds and standalone installed
web apps. The browser also hides it after an Android download is requested,
remembered locally as `android_apk_download_requested_v1`. Starting a download is not proof that the file was
saved or the APK installed; browsers do not expose that confirmation. An
`appinstalled` event hides the shortcut immediately where supported.

## Prepare the website download

From the project folder, run:

```powershell
.\scripts\build_downloads.ps1
```

This builds the APK and the web app, then copies the installer to
`build/web/downloads/volleyflow.apk`. Deploy the entire `build/web` folder to an
HTTPS static host. Preserve the `.apk` file and serve it as
`application/vnd.android.package-archive` or `application/octet-stream`, rather
than redirecting its URL to the app's HTML page.

The download button checks that the file exists. It reports an unavailable
download instead of downloading an HTML error page when the APK is absent.
The script also copies the APK to `web/downloads` for local development. Restart
the development server if it was already running when the file was added. Use
this script for future web releases so the APK is excluded from offline caching.

The current Android project uses Flutter's default debug signing key for release
builds. Configure a private release keystore before public distribution and keep
that key safe so future APKs can update the same installed app. Do not commit
keystores or passwords. Android SDK licenses may need to be reviewed using
`flutter doctor --android-licenses` before the build will succeed.

## Android

Open the hosted website → Install (beside Settings) → Download Android APK.
Open the downloaded file and follow Android's installation prompts. Android may
ask for permission to install apps from the browser used for this download.

## iPhone

Open the hosted website in Safari → Share → Add to Home Screen. Keep
**Open as Web App** enabled if that option appears, then tap Add. Launch the new
Home Screen app while online once so it can finish loading and caching its files.
In Settings, wait for **Ready offline** before disconnecting. If the action is
missing in Safari's Share menu, scroll down to Edit Actions to add it.

## Offline use and data

The build script bundles Roboto and the full CanvasKit renderer locally. It
disables Flutter's generated worker, then runs `dart run
tool/build_offline_worker.dart` to generate a versioned worker containing only
public runtime files. Deployment metadata, APKs and unused renderer variants
are excluded. The worker installs only after every required file is cached;
an incomplete download retains the previous working version. Updating caches
does not remove matches, teams or drafts from localStorage/IndexedDB.

Settings shows Preparing offline access, Ready offline, or a retry action.
Offline registration begins after the first page is rendered and its loading
overlay has closed. The app remains usable while the background cache fills;
Ready offline is not required for online scoring. Startup files use revalidation
when cached so offline preparation can reuse downloads already made by Flutter.
Keep the first load online until Ready offline appears, including the first
launch from the iPhone Home Screen icon. A bookmark alone does not download all
files. Browser storage may be cleared or evicted, so exported backups remain
important. Verify the hosted build in airplane mode before sharing it;
development mode does not test the production offline cache.

For reproducible browser checks, install Playwright as a development-only tool:

```powershell
npm.cmd install --prefix work/browser-check --no-save --package-lock=false playwright
node work/browser-check/node_modules/playwright/cli.js install webkit
node tool/test_offline.cjs
```

The tests use temporary device profiles and an ephemeral local server. They
check cold browser restarts, offline refresh, saved match recovery, absence of
external font requests, offline scoring/time-outs, saved toss and live-draft
recovery, legacy-cache migration, failed download/retry and
subfolder hosting. Chromium checks a full browser process restart; WebKit checks
closing/reopening a page and refreshing offline. Windows Playwright WebKit's
persistent-profile CacheStorage fails even on a minimal non-app page, so that
engine uses a nonpersistent test context. Desktop WebKit tests do not replace
testing app termination/reopening on a real iPhone.

APK files are added after the offline manifest is generated so web visitors do
not cache the Android installer unnecessarily.

The Android app and website have separate local storage. Export a data backup
and upload it to transfer teams and matches. Installing the app does not move
existing browser data automatically. Hosting on a different domain also creates
separate browser storage.

This configures the website and build artifacts; it does not publish the site or
submit a native app to Apple's App Store.
