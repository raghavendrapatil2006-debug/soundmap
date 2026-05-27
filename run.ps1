$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"
$env:PATH = "$env:JAVA_HOME\bin;D:\AndroidSdk\platform-tools;D:\flutter\bin;" + $env:PATH

Set-Location "D:\soundmap\android"

Write-Host "Building APK..." -ForegroundColor Cyan
.\gradlew assembleDebug

$found = Get-ChildItem "D:\soundmap\android\app\build\outputs" -Recurse -Filter "*.apk" | Select-Object -First 1
if ($found) {
    Write-Host "Installing: $($found.FullName)" -ForegroundColor Yellow
    adb install -r $found.FullName
    Write-Host "Done! Open SoundMap on your phone." -ForegroundColor Green
} else {
    Write-Host "APK not found. Build may have failed." -ForegroundColor Red
}