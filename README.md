<div align="center">
  <img src="HelpyFlutter/assets/helpy-logotipo.png" width="220" alt="Logo oficial de Helpy">
  <p><strong>Diario privado offline-first de nutrición, hábitos y entrenamiento de fuerza.</strong></p>
  <p>
    <a href="https://github.com/Gewodev/Helpy_App/actions/workflows/android.yml"><img src="https://github.com/Gewodev/Helpy_App/actions/workflows/android.yml/badge.svg?branch=main" alt="Android CI"></a>
    <a href="https://github.com/Gewodev/Helpy_App/actions/workflows/ios.yml"><img src="https://github.com/Gewodev/Helpy_App/actions/workflows/ios.yml/badge.svg?branch=main" alt="iOS CI"></a>
    <a href="https://github.com/Gewodev/Helpy_App/actions/workflows/web.yml"><img src="https://github.com/Gewodev/Helpy_App/actions/workflows/web.yml/badge.svg?branch=main" alt="Web Deploy"></a>
    <a href="https://gewodev.github.io/Helpy_App/"><img src="https://img.shields.io/badge/Web%20App-Live-16A34A" alt="Web App"></a>
    <img src="https://img.shields.io/badge/Flutter-3.50.3-02569B?logo=flutter&logoColor=white" alt="Flutter 3.50.3">
  </p>
</div>

## Demo en línea

- **App Web**: [gewodev.github.io/Helpy_App](https://gewodev.github.io/Helpy_App/) (despliegue automático desde `main` vía GitHub Actions).
- **Worker API (`/health`)**: `https://helpy-photo.maxcerronbarrial.workers.dev/health` (`catalogSize: 436`, `exercisesSize: 166`, `dailyLimit: 300`, CORS activo).

---

## Capacidades verificadas

| Área | Detalle |
| --- | --- |
| **Catálogo nutricional** | **436 alimentos** sincronizados entre cliente y Edge Function (TPCA CENAN Perú + USDA FoodData Central, `0` outliers Atwater). |
| **Platos compuestos (RAG local)** | **112 recetas regionales** (`555` referencias de ingredientes), BM25 preindexado, sinónimos LATAM, fallback por trigramas Jaccard (`>= 0.42`) y modificadores de porción. |
| **Códigos de barras** | **770 códigos offline** verificados GS1 Mod-10 (`265` Perú `775…`, `270` LATAM, `235` globales) + `101` inline + cascada en vivo `L1 Edge → L2 Supabase verified_barcodes → L3 Open Food Facts → L3.5 USDA Branded → L4 FatSecret v3 → L5 OCR`. |
| **Cámara y galería** | Cámara en vivo dividida en `Comida / Código / Etiqueta`. Al cargar desde galería autodetecta **código → tabla nutricional (OCR) → foto de plato** sin preguntas manuales. |
| **Entrenamiento y hábitos** | **166 ejercicios** con variantes biomecánicas, errores comunes, 1RM Epley, mapa muscular interactivo anterior/posterior, hábitos con racha semanal y temporizador Pomodoro. |
| **Privacidad offline-first** | **SQLite v11** aislado por usuario en el dispositivo. Supabase Auth opcional con confirmación por correo (OTP 6 dígitos + deep link `helpy://auth-callback`) y copia privada con RLS. |
| **Modo adolescente (13–17)** | Enfoque en hábitos, hidratación y movimiento sin déficits calóricos restrictivos ni metas automáticas de pérdida de peso. |

---

## Base científica y reglas de cálculo

| Componente | Modelo / Regla | Dónde se aplica |
| --- | --- | --- |
| **Gasto basal (BMR)** | Mifflin-St Jeor (1990) por defecto; **Katch-McArdle** (`370 + 21.6 × LBM`) si el usuario registra `%` de grasa corporal (`4–60 %`). | `user_profile.dart`, `profile_screen.dart` |
| **Macros y pisos** | Proteína **1,2–2,2 g/kg** (referencia ISSN), grasa esencial `≥ 0,7 g/kg` y carbohidratos como remanente energético (`4P + 4C + 9G`). | `macrosForDiet`, `evaluateMacroEdit` |
| **Metas hacia adelante** | Al personalizar calorías/macros desde Perfil se guarda un registro con fecha efectiva (`history`); los días pasados conservan su meta original. | `app_provider.dart`, `home_screen.dart` |
| **Periodización** | Redistribuye carbohidratos entre días de entrenamiento y descanso manteniendo intacto el promedio calórico semanal. | `periodizedDayTargets` |
| **Control nutricional** | Validación **Atwater** (`±25 %` de tolerancia) y dígito de control **GS1 Mod-10** para productos escaneados y catálogo. | `verify_integrity.mjs`, `worker.mjs`, `food_search_service.dart` |
| **Fuerza** | Estimación de **1RM (fórmula de Epley)** y volumen semanal por grupo muscular. | `training_set.dart`, `progress_screen.dart` |

---

## Arquitectura

```mermaid
flowchart LR
    U[App Flutter 3.50.3\nAndroid · iOS · Web] <--> DB[(SQLite v11\nOffline-first)]
    U -->|Auto-detect galería / cámara| S[Escáner GS1 + OCR ML Kit\n+ RAG local BM25]
    U -->|POST /estimate · /label · /routine\nGET /barcode · /foods/search| W[Cloudflare Worker\nhelpy-photo · CORS · 300/día]
    U <-->|Auth · Backup RLS\nverified_barcodes| SB[(Supabase\nPostgreSQL + Edge v4)]
    W <--> SB
    W --> G[Gemini 3.5 Flash-Lite\nJSON schema estricto]
    W --> OFF[Open Food Facts v2]
    W --> USDA[USDA FoodData Central]
    W --> FS[FatSecret v3 opcional]
    G -->|IDs + gramos| U
```

La IA **nunca** devuelve el total de calorías: identifica ingredientes o campos de etiqueta y el cliente/backend ejecuta toda la aritmética contra el catálogo oficial.

---

## Inicio rápido para colaboradores

### Requisitos
- **Flutter `3.50.3`** / Dart `3.14.3`
- **Java 17+** (local; Java 21 en CI para lint completo AGP 9.3.1) y Android SDK (para APK/AAB)
- **Node.js 24+** y **`pnpm`** (no usar `npm`/`yarn`/`npx`)

### 1. Ejecutar en local (Android / Web)

```powershell
cd HelpyFlutter
flutter pub get --enforce-lockfile
flutter run --no-pub
```

Para habilitar Supabase y un Worker propio, crea `HelpyFlutter/.env.local` (ignorado por Git):

```dotenv
SUPABASE_URL=https://<project-ref>.supabase.co
SUPABASE_PUBLISHABLE_KEY=sb_publishable_...
HELPY_PHOTO_API=https://helpy-photo.maxcerronbarrial.workers.dev/estimate
USDA_FDC_API_KEY=<opcional>
```

Ejecuta con:

```powershell
flutter run --no-pub --dart-define-from-file=.env.local
```

### 2. Verificación completa antes de abrir PR

```powershell
# Integridad de catálogo, platos, códigos de barras y ejercicios
node scripts/verify_integrity.mjs

# Sintaxis y pruebas del Worker Cloudflare
node --check photo-api/worker.mjs
node --test photo-api/worker.test.mjs

# Formato, análisis estático y pruebas Flutter
cd HelpyFlutter
dart format --output=none --set-exit-if-changed lib test
dart analyze --fatal-infos
flutter analyze --no-pub
flutter test --no-pub
```

> En entornos con proxy local, usa `$env:NO_PROXY='localhost,127.0.0.1,::1'` y `--no-pub`.

### 3. Compilar APK Release ARM64 (conservando datos SQLite)

```powershell
flutter precache --android
.\scripts\build_helpy_apk.ps1 -BuildNumber 4015
adb install -r dist\Helpy-release-arm64.apk
```

Usa siempre `adb install -r` (nunca desinstalar) para preservar los registros locales SQLite.

---

## APIs gratuitas y secretos

| Servicio | Variable / Secreto | Para qué sirve | Nivel gratuito |
| --- | --- | --- | --- |
| **Cloudflare Worker (`photo-api`)** | `GEMINI_API_KEY` (secreto Wrangler) | Visión de platos, OCR de respaldo y rutinas (`300/día` UTC) | Gratis en Workers + Gemini API |
| **USDA FoodData Central** | `USDA_FDC_API_KEY` (secreto Wrangler / `--dart-define`) | Búsqueda y códigos `Branded` (GTIN) en `L3.5` sin saturar `DEMO_KEY` (`30 req/h`) | Gratis (`1,000 req/h`) en [fdc.nal.usda.gov](https://fdc.nal.usda.gov/api-key-signup) |
| **Supabase** | `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` (públicos) | Auth, backups privados RLS, `verified_barcodes` y Edge `analyze-food` v4 | Free Tier |
| **Resend / Brevo (SMTP)** | Dashboard Supabase → Auth → SMTP | Activa las plantillas HTML en `supabase/templates/` para correos de confirmación y recuperación | Resend `3,000/mes` · Brevo `300/día` |
| **FatSecret v3** *(opcional)* | `FATSECRET_CLIENT_ID`, `FATSECRET_CLIENT_SECRET` | Capa `L4` de códigos de barras | Opcional |

Despliegue del Worker:

```powershell
pnpm dlx wrangler@4.173.1 deploy --config photo-api/wrangler.toml
pnpm dlx wrangler@4.173.1 secret put USDA_FDC_API_KEY --config photo-api/wrangler.toml
```

---

## Flujo de ramas y CI/CD

| Rama / Workflow | Propósito |
| --- | --- |
| `main` | Rama estable de producción. Cada push dispara CI Web (GitHub Pages), Android e iOS. |
| `dev` | Integración previa antes de promover cambios a `main`. |
| `.github/workflows/android.yml` | Formato, análisis, tests Flutter, tests Worker y build Android release. |
| `.github/workflows/ios.yml` | Build iOS release sin firma y verificación de modelos ML Kit. |
| `.github/workflows/web.yml` | Despliegue automático a [gewodev.github.io/Helpy_App](https://gewodev.github.io/Helpy_App/). |

Consulta [CONTRIBUTING.md](CONTRIBUTING.md), [photo-api/README.md](photo-api/README.md) y `docs/` para más detalles de arquitectura y contribución.

---

## Estructura del repositorio

| Ruta | Contenido |
| --- | --- |
| `HelpyFlutter/lib/` | Pantallas, providers (`AppProvider`, `AuthProvider`), SQLite v11, modelos, servicios RAG y tema adaptable claro/oscuro. |
| `HelpyFlutter/assets/` | `nutrition_catalog.json` (`436`), `barcodes_pe.json` (`770`), atlas muscular SVG, animaciones WebP de ejercicios, tipografía Manrope y logo oficial. |
| `HelpyFlutter/test/` | Suite automatizada de widgets, persistencia, nutrición, entrenamiento, nube/auth y servicios. |
| `photo-api/` | Worker Cloudflare (`worker.mjs`, `wrangler.toml`, `exercises_index.json`, `worker.test.mjs`). |
| `supabase/` | Migraciones SQL (backups privados, cuota, `verified_barcodes`), Edge Function `analyze-food` y plantillas HTML. |
| `scripts/` | `build_helpy_apk.ps1` (build ARM64 firmado) y `verify_integrity.mjs` (auditoría de datos). |

---

## Licencias y atribuciones

- **Datos nutricionales**: USDA FoodData Central (CC0), TPCA CENAN Perú (INS), Open Food Facts (ODbL 1.0).
- **Ejercicios y anatomía**: `yuhonas/free-exercise-db` (Unlicense), `HichamELBSI/react-native-body-highlighter` (MIT), `bryllim/workout-guide` (MIT) y `everkinetic/data` (CC BY-SA 4.0).
- **Tipografía**: Manrope (SIL Open Font License 1.1).
- **Código propio**: MIT (salvo indicación contraria).
