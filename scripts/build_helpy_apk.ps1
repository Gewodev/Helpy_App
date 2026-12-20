# Helpy — Compilación de APK Release optimizado y copia a ruta conocida
$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $PSScriptRoot
$AppDir = Join-Path $RepoRoot "HelpyFlutter"
$DistDir = Join-Path $RepoRoot "dist"
$TargetApk = Join-Path $DistDir "Helpy-release-arm64.apk"

Set-Location $RepoRoot

Write-Host "==> 1. Sincronizando catálogo nutricional oficial..." -ForegroundColor Cyan
Copy-Item "HelpyFlutter\assets\nutrition_catalog.json" "supabase\functions\analyze-food\catalog.json" -Force

Set-Location $AppDir

Write-Host "==> 2. Verificando código y pruebas (cero errores)..." -ForegroundColor Cyan
dart format lib test
if ($LASTEXITCODE -ne 0) { throw "dart format falló." }
dart analyze --fatal-infos
if ($LASTEXITCODE -ne 0) { throw "dart analyze encontró errores. Corrige antes de compilar." }
flutter test --no-pub
if ($LASTEXITCODE -ne 0) { throw "flutter test falló. Corrige las pruebas antes de compilar." }

Write-Host "==> 3. Compilando APK Release firmado y optimizado por arquitectura (arm64)..." -ForegroundColor Cyan
flutter build apk --release --split-per-abi
if ($LASTEXITCODE -ne 0) { throw "flutter build apk falló." }

$ApkOutputDir = Join-Path $AppDir "build\app\outputs\flutter-apk"
$BuiltArm64 = Join-Path $ApkOutputDir "app-arm64-v8a-release.apk"
$BuiltArmv7 = Join-Path $ApkOutputDir "app-armeabi-v7a-release.apk"
if (-not (Test-Path $BuiltArm64)) {
  throw "No se encontró el APK arm64 compilado en $BuiltArm64"
}

if (-not (Test-Path $DistDir)) {
  New-Item -ItemType Directory -Path $DistDir | Out-Null
}

Copy-Item $BuiltArm64 $TargetApk -Force
if (Test-Path $BuiltArmv7) {
  Copy-Item $BuiltArmv7 (Join-Path $DistDir "Helpy-release-armv7.apk") -Force
}
$SizeMb = [math]::Round((Get-Item $TargetApk).Length / 1MB, 2)
Write-Host ""
Write-Host "APK firmado listo ($SizeMb MB): $TargetApk" -ForegroundColor Green

$DesktopDir = [Environment]::GetFolderPath("Desktop")
if ($DesktopDir -and (Test-Path $DesktopDir)) {
  $DesktopApk = Join-Path $DesktopDir "Helpy-release-arm64.apk"
  Copy-Item $BuiltArm64 $DesktopApk -Force
  Write-Host "Copia adicional en Escritorio: $DesktopApk" -ForegroundColor Green
}

# Instalación opcional directa si hay celular conectado por USB
$adbCmd = Get-Command adb -ErrorAction SilentlyContinue
if ($adbCmd) {
  $usbDevices = (adb devices) | Select-String -Pattern "\tdevice$" | Where-Object { $_.Line -notmatch "^emulator-" }
  if ($usbDevices) {
    $install = Read-Host "¿Celular Android detectado por USB. Instalar Helpy ahora? (S/n)"
    if ($install -notmatch "^[nN]") {
      adb install -r $TargetApk
      Write-Host "Helpy instalado correctamente en tu celular." -ForegroundColor Green
    }
  }
}

# Abrir carpeta en el Explorador seleccionando el APK
Start-Process explorer.exe "/select,`"$TargetApk`""
