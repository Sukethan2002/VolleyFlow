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

## Offline use and data

The build script bundles the web renderer locally and enables Flutter 3.38's
offline service worker. After activation, the website requests caching of the
remaining app assets. Keep the first load online until these finish. Verify the
hosted build in airplane mode before sharing it; development mode does not test
the production offline cache.

APK files are added after the offline manifest is generated so web visitors do
not cache the Android installer unnecessarily.

The Android app and website have separate local storage. Export a data backup
and upload it to transfer teams and matches. Installing the app does not move
existing browser data automatically. Hosting on a different domain also creates
separate browser storage.

This configures the website and build artifacts; it does not publish the site or
submit a native app to Apple's App Store.
