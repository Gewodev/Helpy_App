# Helpy — Despliegue remoto en Supabase (sin Docker) + pruebas + lanzamiento en emulador Android
# No almacena secretos en disco ni en Git.

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $RepoRoot

Write-Host "==> 1. Sincronizando catálogo nutricional oficial en Edge Function..." -ForegroundColor Cyan
Copy-Item "HelpyFlutter\assets\nutrition_catalog.json" "supabase\functions\analyze-food\catalog.json" -Force

if (Test-Path "supabase\migrations\20261219_photo_quota.sql") {
  Remove-Item "supabase\migrations\20261219_photo_quota.sql" -Force
}

Write-Host "==> 2. Aplicando configuración Auth (registro directo sin confirmación por correo) en Supabase..." -ForegroundColor Cyan
pnpm dlx supabase config push --yes

Write-Host "==> 3. Previsualizando migraciones remotas en gcczueebdtrasvsfpihu (sin Docker)..." -ForegroundColor Cyan
pnpm dlx supabase db push --dry-run --remote

$confirmDb = Read-Host "¿Aplicar migración de cuota diaria al proyecto remoto gcczueebdtrasvsfpihu? (s/N)"
if ($confirmDb -match "^[sSyY]") {
  pnpm dlx supabase db push --yes --remote
}

Write-Host "==> 4. Desplegando Edge Function analyze-food..." -ForegroundColor Cyan
pnpm dlx supabase functions deploy analyze-food --yes

Write-Host "==> 5. Ejecutando pruebas del backend y de Flutter..." -ForegroundColor Cyan
node --test photo-api/worker.test.mjs

Set-Location (Join-Path $RepoRoot "HelpyFlutter")
dart format lib test
dart analyze --fatal-infos
flutter test --no-pub

Write-Host "==> 6. Detectando emulador Android activo..." -ForegroundColor Green
$emuLine = (flutter devices) | Select-String -Pattern "emulator-\d+" | Select-Object -First 1
if ($emuLine -and $emuLine.Line -match "(emulator-\d+)") {
  $deviceId = $Matches[1]
  Write-Host "Lanzando Helpy en $deviceId..." -ForegroundColor Green
  flutter run -d $deviceId
} else {
  Write-Host "No se detectó un emulador Android encendido. Lanzando en el dispositivo por defecto..." -ForegroundColor Yellow
  flutter run
}
