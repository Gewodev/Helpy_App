# Helpy — Compilación de APK Release optimizado y copia a ruta conocida
param(
  [int]$BuildNumber = 4019,
  [string]$PhotoApi = "https://helpy-photo.maxcerronbarrial.workers.dev/estimate",
  [switch]$NonInteractive
)
$ErrorActionPreference = "Stop"

$env:NO_PROXY = "localhost,127.0.0.1,::1"
$env:no_proxy = $env:NO_PROXY
$CaCert = if ($env:SSL_CERT_FILE) { $env:SSL_CERT_FILE } elseif ($env:GIT_SSL_CAINFO) { $env:GIT_SSL_CAINFO } else { $null }
if ($CaCert -and (Test-Path $CaCert)) {
  $env:SSL_CERT_FILE = $CaCert
  $env:DART_VM_OPTIONS = "--root-certs-file=$CaCert"
}

$RepoRoot = Split-Path -Parent $PSScriptRoot
$AppDir = Join-Path $RepoRoot "HelpyFlutter"
$DistDir = Join-Path $RepoRoot "dist"
$TargetApk = Join-Path $DistDir "Helpy-release-arm64.apk"

Set-Location $RepoRoot

Write-Host "==> 0. Verificando JDK 17+/21+, Gradle 9.5.0, AGP 9.3.1, Kotlin y firma Release..." -ForegroundColor Cyan

function Get-JavaMajorVersion([string]$JavaExe) {
  if (-not (Test-Path $JavaExe)) { return 0 }
  $prevPref = $ErrorActionPreference
  $ErrorActionPreference = "Continue"
  try {
    $out = & $JavaExe -version 2>&1 | Out-String
  } finally {
    $ErrorActionPreference = $prevPref
  }
  if ($out -match 'version "(\d+)') { return [int]$Matches[1] }
  return 0
}

$JdkCandidates = @()
if ($env:JAVA_HOME) { $JdkCandidates += $env:JAVA_HOME }
$JdkCandidates += @(
  "C:\Program Files\Android\Android Studio\jbr",
  "C:\Program Files\Android\Android Studio\jre"
)
foreach ($base in @("C:\Program Files\Eclipse Adoptium", "C:\Program Files\Microsoft", "C:\Program Files\Java", "C:\Developer")) {
  if (Test-Path $base) {
    $JdkCandidates += (Get-ChildItem $base -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match "jdk-?2[1-9]|jbr-?2[1-9]|jdk-?17" } | Sort-Object Name -Descending | ForEach-Object { $_.FullName })
  }
}
if (Test-Path "C:\Developer\jdk-17") {
  $JdkCandidates += (Get-ChildItem "C:\Developer\jdk-17" -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending | ForEach-Object { $_.FullName })
}

$SelectedJdk = $null
$SelectedJavaVer = 0
foreach ($cand in ($JdkCandidates | Select-Object -Unique)) {
  $javaExe = Join-Path $cand "bin\java.exe"
  $ver = Get-JavaMajorVersion $javaExe
  if ($ver -ge 21) {
    $SelectedJdk = $cand
    $SelectedJavaVer = $ver
    break
  }
  if ($ver -ge 17 -and $SelectedJavaVer -lt 17) {
    $SelectedJdk = $cand
    $SelectedJavaVer = $ver
  }
}
if (-not $SelectedJdk) {
  throw "Flutter Android requiere JDK 17+ (recomendado JDK 21 para lint completo AGP 9.3.1)."
}
$env:JAVA_HOME = $SelectedJdk
$env:PATH = "$(Join-Path $SelectedJdk 'bin');$env:PATH"
if ($SelectedJavaVer -ge 21) {
  Write-Host "    JDK OK ($SelectedJavaVer, lint completo): $SelectedJdk" -ForegroundColor DarkGray
} else {
  Write-Host "    JDK OK ($SelectedJavaVer): $SelectedJdk (lintVitalAnalyzeRelease omitido automáticamente en JDK < 21; CI corre JDK 21)" -ForegroundColor Yellow
}

$WrapperProps = Join-Path $AppDir "android\gradle\wrapper\gradle-wrapper.properties"
if (-not (Test-Path $WrapperProps)) {
  throw "No se encontró $WrapperProps"
}
$WrapperText = Get-Content $WrapperProps -Raw
if ($WrapperText -match "gradle-(\d+)\.(\d+)\.(\d+)") {
  $GradleVer = [version]"$($Matches[1]).$($Matches[2]).$($Matches[3])"
  if ($GradleVer -lt [version]"9.5.0") {
    throw "Gradle Wrapper ($GradleVer) es menor a la versión recomendada por Flutter 3.50 (9.5.0). Actualiza $WrapperProps."
  }
  Write-Host "    Gradle Wrapper OK: $GradleVer" -ForegroundColor DarkGray
}
$SettingsGradle = Join-Path $AppDir "android\settings.gradle.kts"
if (Test-Path $SettingsGradle) {
  $SettingsText = Get-Content $SettingsGradle -Raw
  if ($SettingsText -match 'id\("com\.android\.application"\)\s+version\s+"(\d+\.\d+\.\d+)"') {
    $AgpVer = [version]$Matches[1]
    if ($AgpVer -lt [version]"9.3.1") {
      throw "Android Gradle Plugin ($AgpVer) es menor a la versión recomendada por Flutter 3.50 (9.3.1)."
    }
    Write-Host "    AGP OK: $AgpVer" -ForegroundColor DarkGray
  }
  if ($SettingsText -match 'id\("org\.jetbrains\.kotlin\.android"\)\s+version\s+"(\d+\.\d+\.\d+)"') {
    Write-Host "    Kotlin Gradle Plugin OK: $($Matches[1])" -ForegroundColor DarkGray
  }
}

$SigningVars = @(
  "HELPY_ANDROID_KEYSTORE",
  "HELPY_ANDROID_STORE_PASSWORD",
  "HELPY_ANDROID_KEY_ALIAS",
  "HELPY_ANDROID_KEY_PASSWORD"
)
$SetSigning = @($SigningVars | Where-Object { -not [string]::IsNullOrWhiteSpace([Environment]::GetEnvironmentVariable($_)) })
if ($SetSigning.Count -eq 4) {
  $KeystorePath = [Environment]::GetEnvironmentVariable("HELPY_ANDROID_KEYSTORE")
  if (-not (Test-Path $KeystorePath)) {
    throw "HELPY_ANDROID_KEYSTORE apunta a un archivo inexistente: $KeystorePath"
  }
  Write-Host "    Firma Release OK: keystore personalizado (helpyRelease)." -ForegroundColor Green
} elseif ($SetSigning.Count -gt 0) {
  $MissingSigning = @($SigningVars | Where-Object { $SetSigning -notcontains $_ })
  throw "Configuración de firma incompleta. Faltan: $($MissingSigning -join ', '). Define las 4 variables HELPY_ANDROID_* juntas o límpialas para usar firma local."
} else {
  Write-Host "    Firma Release: clave debug local (compatible con tus builds locales previos; sin variables HELPY_ANDROID_*)." -ForegroundColor Yellow
}

Write-Host "==> 1. Sincronizando catálogo nutricional oficial..." -ForegroundColor Cyan
Copy-Item "HelpyFlutter\assets\nutrition_catalog.json" "supabase\functions\analyze-food\catalog.json" -Force

Set-Location $AppDir

$PublockPath = Join-Path $AppDir "pubspec.lock"
if (-not (Test-Path $PublockPath)) {
  Write-Host "==> 1.5. Restaurando dependencias de Flutter (falta pubspec.lock)..." -ForegroundColor Cyan
  flutter pub get
  if ($LASTEXITCODE -ne 0) { throw "flutter pub get falló." }
}

Write-Host "==> 2. Verificando código y pruebas (cero errores)..." -ForegroundColor Cyan
dart format lib test
if ($LASTEXITCODE -ne 0) { throw "dart format falló." }
dart analyze --fatal-infos
if ($LASTEXITCODE -ne 0) { throw "dart analyze encontró errores. Corrige antes de compilar." }
flutter analyze --no-pub
if ($LASTEXITCODE -ne 0) { throw "flutter analyze encontró errores. Corrige antes de compilar." }
flutter test --no-pub
if ($LASTEXITCODE -ne 0) { throw "flutter test falló. Corrige las pruebas antes de compilar." }

Write-Host "==> 3. Compilando APK Release firmado y optimizado por arquitectura (arm64, build $BuildNumber)..." -ForegroundColor Cyan
flutter build apk --release --split-per-abi --target-platform android-arm64 --no-pub --build-number=$BuildNumber --dart-define=HELPY_PHOTO_API=$PhotoApi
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
$Hash = (Get-FileHash -Algorithm SHA256 $TargetApk).Hash
Write-Host ""
Write-Host "APK firmado listo ($SizeMb MB): $TargetApk" -ForegroundColor Green
Write-Host "SHA-256: $Hash" -ForegroundColor DarkGray

$DesktopDir = [Environment]::GetFolderPath("Desktop")
if ($DesktopDir -and (Test-Path $DesktopDir)) {
  $DesktopApk = Join-Path $DesktopDir "Helpy-release-arm64.apk"
  Copy-Item $BuiltArm64 $DesktopApk -Force
  Write-Host "Copia adicional en Escritorio: $DesktopApk" -ForegroundColor Green
}

if (-not $NonInteractive -and [Environment]::UserInteractive) {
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
}
