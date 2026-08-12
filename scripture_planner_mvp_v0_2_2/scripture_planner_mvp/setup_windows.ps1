$ErrorActionPreference = "Stop"

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  throw "Flutter is not installed or is not on PATH. Install Flutter, reopen PowerShell, and run this script again."
}

Write-Host "Checking Flutter installation..."
flutter doctor
flutter config --enable-windows-desktop

$backup = Join-Path $env:TEMP ("scripture_planner_backup_" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $backup | Out-Null

$items = @("pubspec.yaml", "analysis_options.yaml", "lib", "assets", "test", "tools", "docs", "examples", "supabase", "README.md", "PROJECT_STATUS.md", ".gitignore")
foreach ($item in $items) {
  if (Test-Path $item) {
    Copy-Item $item $backup -Recurse -Force
  }
}

Write-Host "Generating Android and Windows runner files..."
flutter create --platforms=android,windows --org com.toye.scriptureplanner --project-name scripture_planner .

foreach ($item in $items) {
  $source = Join-Path $backup $item
  if (Test-Path $source) {
    if (Test-Path $item) { Remove-Item $item -Recurse -Force }
    Copy-Item $source . -Recurse -Force
  }
}
Remove-Item $backup -Recurse -Force

$gradleKts = "android/app/build.gradle.kts"
if (Test-Path $gradleKts) {
  $content = Get-Content $gradleKts -Raw
  $content = $content -replace "minSdk = flutter.minSdkVersion", "minSdk = 24"
  Set-Content $gradleKts $content -Encoding UTF8
}

$gradleGroovy = "android/app/build.gradle"
if (Test-Path $gradleGroovy) {
  $content = Get-Content $gradleGroovy -Raw
  $content = $content -replace "minSdkVersion flutter.minSdkVersion", "minSdkVersion 24"
  Set-Content $gradleGroovy $content -Encoding UTF8
}

$manifest = "android/app/src/main/AndroidManifest.xml"
if (Test-Path $manifest) {
  $content = Get-Content $manifest -Raw
  if ($content -notmatch "android.permission.INTERNET") {
    $permission = '    <uses-permission android:name="android.permission.INTERNET" />'
    $content = $content -replace '(<manifest[^>]*>)', "`$1`n$permission"
  }
  if ($content -notmatch "android.intent.action.TTS_SERVICE") {
    $queries = @"
    <queries>
        <intent>
            <action android:name="android.intent.action.TTS_SERVICE" />
        </intent>
    </queries>
"@
    $content = $content -replace "<application", ($queries + "`n    <application")
  }
  Set-Content $manifest $content -Encoding UTF8
}

Write-Host "Installing Flutter packages..."
flutter pub get

Write-Host "Analyzing project..."
flutter analyze

Write-Host "Running tests..."
flutter test

Write-Host "Setup complete. Run: flutter run -d windows"
