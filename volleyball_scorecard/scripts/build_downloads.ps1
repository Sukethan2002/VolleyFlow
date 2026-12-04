$ErrorActionPreference = 'Stop'
Push-Location (Split-Path $PSScriptRoot -Parent)
try {
    flutter build apk --release
    if ($LASTEXITCODE -ne 0) { throw 'Android APK build failed.' }
    # Exclude the previous generated APK from the offline resource manifest.
    if (Test-Path -LiteralPath web/downloads/volleyflow.apk) {
        Remove-Item -LiteralPath web/downloads/volleyflow.apk
    }
    if (Test-Path -LiteralPath build/web/downloads/volleyflow.apk) {
        Remove-Item -LiteralPath build/web/downloads/volleyflow.apk
    }
    # Bundle the renderer locally for use without a network connection.
    flutter build web --release --pwa-strategy=none --no-web-resources-cdn
    if ($LASTEXITCODE -ne 0) { throw 'Web build failed.' }
    dart run tool/build_offline_worker.dart
    if ($LASTEXITCODE -ne 0) { throw 'Offline worker generation failed.' }
    # Add the APK after the offline manifest is generated. iPhone visitors do
    # not need to cache a large Android installer to use the web app offline.
    New-Item -ItemType Directory -Force -Path build/web/downloads | Out-Null
    Copy-Item -LiteralPath build/app/outputs/flutter-apk/app-release.apk -Destination build/web/downloads/volleyflow.apk
    New-Item -ItemType Directory -Force -Path web/downloads | Out-Null
    Copy-Item -LiteralPath build/app/outputs/flutter-apk/app-release.apk -Destination web/downloads/volleyflow.apk
    Write-Host 'Ready to host: build/web (includes downloads/volleyflow.apk)'
} finally {
    Pop-Location
}
