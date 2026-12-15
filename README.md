<img src="HelpyFlutter/assets/helpy-mark.png" alt="Logo de Helpy" width="72">

# Helpy

[![Compilación Android](https://github.com/Gewodev/Helpy_App/actions/workflows/android.yml/badge.svg?branch=main)](https://github.com/Gewodev/Helpy_App/actions/workflows/android.yml)

Aplicación móvil multiplataforma (**Android e iOS**, compatible con escritorio Flutter para lógica compartida) para llevar registro privado de **nutrición, hidratación, hábitos, enfoque y entrenamiento anatómico**. Toda la información del usuario se almacena localmente por cuenta en **SQLite v9** sin exigir nube ni suscripciones de pago.

[Arquitectura Super-App (Ultra-Reporte)](docs/arquitectura-super-app-helpy.md) · [Guía de contribución](CONTRIBUTING.md) · [Referencias de interfaz](docs/referencias-de-interfaz.md) · [Incidencias](https://github.com/Gewodev/Helpy_App/issues) · [Pull Requests](https://github.com/Gewodev/Helpy_App/pulls) · [Releases](https://github.com/Gewodev/Helpy_App/releases)

## Qué incluye Helpy

- **Diario nutricional unificado y cálculo energético diario:** Búsqueda instantánea offline con **135 ingredientes base** y **77 platos compuestos** peruanos y latinoamericanos (`FoodRagEngine`), cascada de códigos de barras (caché SQLite local -> `world` -> `pe` -> `es` -> rescate OCR o foto de código de barras en galería), normalización comercial de marca y presentación, miniaturas privadas y editor táctil `25 g–800 g` con desglose vivo por ingrediente (`±5 g`/`±15 g`), exclusión y selector de momento del día junto a *Agregar comida*.
- **Estimación por foto opcional (`photo-api/`):** Análisis visual con **Gemini Flash-Lite** mediante el Worker Cloudflare propio desplegado en `https://helpy-photo.maxcerronbarrial.workers.dev`. Solo se activa cuando se configura `HELPY_PHOTO_API` al compilar y previo consentimiento explícito del dominio de destino; cada ingrediente resultante es editable antes de guardar.
- **Relojes inteligentes, hidratación y gasto calórico unificado:** Conteo de pasos y lectura de calorías activas desde relojes sincronizados vía **Health Connect** (Android: Huawei Health, Samsung Health, Wear OS) o **Apple Salud** (iOS), combinados con el gasto estimado de fuerza dentro del balance diario del Diario.
- **Onboarding y recomposición corporal:** Cálculo metabólico con soporte para *Bajar Grasa*, *Recomposición Corporal* (`2.0 g/kg` proteína), *Mantener Peso* y *Aumentar Masa Muscular*, además de disciplina deportiva y días semanales de entrenamiento.
- **Hábitos y Enfoque minimalista:** Creación estructurada de hábitos con racha y recordatorio horario diario sin etiquetas ruidosas, junto con temporizador Pomodoro de pantalla horizontal fluida y **Bloc de notas** persistente en SQLite.
- **Entrenamiento anatómico y rutinas en 3 fases:** Biblioteca offline de **100 ejercicios** (**387 WebPs**, incluidos **29** con arte anatómico limpio de un solo color en claro/oscuro y **71** con trazo monocromo adaptativo CC BY-SA 4.0), variantes biomecánicas de agarre/ángulo (`ExerciseVariant`), mapa muscular frontal/posterior por intensidad semanal real, creador dinámico de rutinas (*Calentamiento · Principal · Estiramiento*) con soporte de ejercicios *Por tiempo* (`Pausar`, `+10 s`), confirmación de salida/minimización con barra flotante en `MainShell`, cuenta regresiva `3 · 2 · 1` y resumen post-entreno editable antes del guardado atómico.

---

## Instalación y ejecución multiplataforma

Helpy utiliza **Flutter 3.44** y **Dart 3.12**. Las compilaciones nativas están preparadas para **Android** e **iOS**, y toda la lógica de datos, RAG y pruebas unitarias/widget corren directamente en **Windows, macOS y Linux**.

### Requisitos previos

- **Comunes:** Git, Flutter 3.44.x (`dart` 3.12.x en `PATH`) y Node.js `>= 20` con `pnpm` (para probar o desplegar `photo-api/`).
- **Android (Windows / macOS / Linux):** Java JDK 17, Android SDK (`platform-tools` + build-tools) y un dispositivo físico con depuración USB o el emulador del proyecto (`HelpyDevice`).
- **iOS (macOS):** Xcode actualizado, Command Line Tools, CocoaPods (`sudo gem install cocoapods`) y Simulator (`open -a Simulator`). [Info.plist](HelpyFlutter/ios/Runner/Info.plist) declara `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription` y `NSHealthShareUsageDescription`.

### Puesta en marcha local

```sh
git clone https://github.com/Gewodev/Helpy_App.git
cd Helpy_App/HelpyFlutter
flutter doctor -v
flutter pub get
flutter devices
```

#### Ejecutar o emular en Android conservando SQLite

```sh
flutter emulators --launch HelpyDevice
flutter run
```

> [!TIP]
> Para instalar compilaciones nuevas sobre un dispositivo o emulador sin perder cuentas, fotos ni historial SQLite, usa siempre `adb install -r build/app/outputs/flutter-apk/app-debug.apk` (nunca `adb uninstall`). Si se requiere probar con foto IA activa, compila pasando `--dart-define=HELPY_PHOTO_API=https://<tu-worker>.workers.dev/estimate`.

#### Ejecutar en iOS (macOS)

```sh
open -a Simulator
cd ios && pod install && cd ..
flutter run -d ios
```

### Worktrees en Orca

1. Importa `Gewodev/Helpy_App` en Orca tomando `origin/main` como base.
2. El archivo [orca.yaml](orca.yaml) ejecuta `flutter pub get` automáticamente en `HelpyFlutter/`.
3. En Windows, mantén rutas de carpeta en **ASCII puro** cuando compiles en modo `--release`, evitando fallos AOT por tildes o espacios no ASCII.

---

## Flujo de colaboración, ramas y etiquetas

Cualquier colaborador puede clonar, emular, editar, probar en su rama y proponer cambios ordenados hacia `dev` o `main`:

```text
  tu-rama (feat/* | fix/* | ui/* | docs/* | test/*)
         │
         ▼  PR verificada (dart format + analyze + flutter test + CI Android)
        dev  (integración continua y validación en emulador / iOS)
         │
         ▼  Promoción de versión estable
       main  ──▶  git tag -a vX.Y.Z  ──▶  Release / APK / App Bundle
```

### Nomenclatura de ramas

| Rama / prefijo | Base | Destino | Uso |
| --- | --- | --- | --- |
| `main` | — | Producción | Línea principal estable lista para compilar y publicar versión. |
| `dev` | `main` | `main` | Integración de nuevas funcionalidades y pruebas en dispositivo. |
| `feat/<tema>` | `dev` / `main` | `dev` | Nueva pantalla, rutina, cálculo o integración (ej. `feat/platos-peruanos`). |
| `fix/<tema>` | `dev` / `main` | `dev` | Corrección de errores funcionales o de layout (`320 dp` / `145 %`). |
| `ui/<tema>` | `dev` | `dev` | Ajustes visuales, contraste claro/oscuro o ilustraciones anatómicas. |
| `docs/<tema>` | `dev` | `dev` | Documentación, arquitectura, README y licencias. |
| `test/<tema>` | `dev` | `dev` | Nuevas pruebas unitarias, widget, integración o base de datos. |
| `hotfix/<tema>` | `main` | `main` y `dev` | Correcciones urgentes sobre una compilación publicada. |

### Paso a paso para contribuir y publicar una rama

```sh
# 1. Sincroniza ramas remotas
git fetch origin
git switch main
git pull --ff-only

# 2. Crea tu rama descriptiva
git switch -c feat/mi-mejora

# 3. Emula y verifica antes de commitear (desde HelpyFlutter/)
dart format lib test
dart analyze --fatal-infos
flutter analyze --no-pub
flutter test --no-pub

# 4. Commits atómicos con Conventional Commits
git add <archivos>
git commit -m "feat(diario): añadir filtro de platos compuestos"

# 5. Publica tu rama y abre Pull Request en GitHub
git push -u origin feat/mi-mejora
```

Al abrir la Pull Request en [GitHub](https://github.com/Gewodev/Helpy_App/pulls), usa prefijos **Conventional Commits** (`feat:`, `fix:`, `ui:`, `docs:`, `refactor:`, `test:`, `chore:`), enlaza capturas claro/oscuro a `320 dp` si tocaste vistas y espera la ejecución verde de [android.yml](.github/workflows/android.yml).

### Etiquetas (Labels) del repositorio

| Etiqueta | Cuándo aplicarla |
| --- | --- |
| `feat` | Nueva capacidad visible en Diario, Hábitos, Enfoque, Entreno o Perfil. |
| `bug` | Fallo de persistencia, concurrencia o `RenderFlex overflow`. |
| `ui/ux` | Jerarquía visual, contraste claro/oscuro y activos vectoriales. |
| `database` | Migraciones SQLite, transacciones o índices por `user_id`. |
| `android` | Permisos Health Connect, Gradle o empaquetado APK / AAB. |
| `ios` | `Info.plist`, Apple Vision, Apple Health o compilación Xcode. |
| `ia-photo` | Worker `photo-api/`, `GeminiService`, consentimiento y validación RAG. |
| `docs` | Cambios en `README.md`, `CONTRIBUTING.md`, `docs/` o licencias. |
| `test` | Cobertura unitaria, widget o integración sin regresiones. |
| `priority:high` | Bloqueante de compilación, seguridad o pérdida de datos. |

---

## Verificación, despliegue del Worker y compilación APK

### 1. Pruebas y análisis local (obligatorio antes de merge)

```sh
node --check photo-api/worker.mjs
node --test photo-api/worker.test.mjs
pnpm dlx wrangler@4.173.1 deploy --config photo-api/wrangler.toml --dry-run

cd HelpyFlutter
dart format --output=none --set-exit-if-changed lib test
dart analyze --fatal-infos
flutter analyze --no-pub
flutter test --no-pub
```

### 2. Despliegue de Foto IA (`photo-api/`) y compilación final APK

El cliente Android/iOS jamás almacena la clave de Gemini. El Worker ya está desplegado en `https://helpy-photo.maxcerronbarrial.workers.dev` (`GET /health` reporta `ok: true`, `model: gemini-3.1-flash-lite`, `catalogSize: 135`); para habilitar el análisis fotográfico remoto sin exponer claves en la app basta con configurar el secreto en Cloudflare (con Node >= 20 / pnpm):

```sh
pnpm dlx wrangler@4.173.1 secret put GEMINI_API_KEY --config photo-api/wrangler.toml
```

Y para compilar una versión nueva apuntando explícitamente al Worker:

```sh
cd HelpyFlutter
flutter build apk --profile --target-platform android-arm64 --build-number=2 --dart-define=HELPY_PHOTO_API=https://helpy-photo.maxcerronbarrial.workers.dev/estimate --no-pub
```

Para elevar el código de compilación sin tocar `HelpyFlutter/pubspec.yaml` (`version: 1.0.0+1`), añade `--build-number=<numero>`. Variables de firma Release en Gradle: `HELPY_ANDROID_APPLICATION_ID`, `HELPY_ANDROID_KEYSTORE`, `HELPY_ANDROID_STORE_PASSWORD`, `HELPY_ANDROID_KEY_ALIAS`, `HELPY_ANDROID_KEY_PASSWORD`.

### 3. Pase a producción y actualizaciones

1. **Activar Foto IA en Cloudflare Workers (`photo-api/`):**
   - Carga la clave secreta de Gemini en el Worker ya desplegado (`https://helpy-photo.maxcerronbarrial.workers.dev`) y verifica que responda `"configured": true` en `/health`:
     ```sh
     pnpm dlx wrangler@4.173.1 secret put GEMINI_API_KEY --config photo-api/wrangler.toml
     curl -s https://helpy-photo.maxcerronbarrial.workers.dev/health
     ```
   - Antes de tráfico público masivo, ajusta `DAILY_PHOTO_LIMIT` en [`photo-api/wrangler.toml`](photo-api/wrangler.toml) y añade autenticación en el borde para evitar que terceros agoten la cuota compartida.
2. **Firma Release Android (Google Play / distribución pública) y App Bundle:**
   - Genera un keystore privado fuera del repositorio con `keytool -genkeypair -v -keystore helpy-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias helpy`.
   - Exporta `HELPY_ANDROID_APPLICATION_ID` y las cuatro variables de firma (`HELPY_ANDROID_KEYSTORE`, `HELPY_ANDROID_STORE_PASSWORD`, `HELPY_ANDROID_KEY_ALIAS`, `HELPY_ANDROID_KEY_PASSWORD`), y compila el `.aab` con `--dart-define=HELPY_PHOTO_API=https://helpy-photo.maxcerronbarrial.workers.dev/estimate --no-pub`:
     ```sh
     cd HelpyFlutter
     flutter build appbundle --release --build-number=<N> --dart-define=HELPY_PHOTO_API=https://helpy-photo.maxcerronbarrial.workers.dev/estimate --no-pub
     ```
3. **Actualizaciones seguras sin perder SQLite:**
   - Usa siempre un `--build-number` estrictamente mayor al `versionCode` instalado (por ejemplo `4006` sobre `4005`) y conserva exactamente la misma firma criptográfica; [`DatabaseHelper`](HelpyFlutter/lib/database/database_helper.dart) aplica migraciones automáticas no destructivas `v1 -> v9` al iniciar y actualiza con `adb install -r <ruta.apk>` (nunca `adb uninstall`).

---

## Arquitectura de base de datos local (SQLite v9)

[`DatabaseHelper`](HelpyFlutter/lib/database/database_helper.dart) gestiona una base SQLite privada y aislada por `user_id`:

- **Integridad y concurrencia:** `PRAGMA foreign_keys = ON`, `PRAGMA busy_timeout = 5000`, `WAL` (`PRAGMA journal_mode = WAL` + `PRAGMA synchronous = NORMAL`) y verificación `PRAGMA quick_check`.
- **Tablas (14):** `users`, `sessions`, `profiles`, `weight_logs`, `height_logs`, `food_logs`, `water_logs`, `training_sets`, `barcode_cache`, `habits`, `habit_logs`, `focus_sessions`, `workout_routines` y `app_settings` (preferencias de enfoque, disciplina deportiva y horarios de rutinas).
- **Migraciones no destructivas (`v1 -> v9`):** ampliaciones mediante `CREATE TABLE IF NOT EXISTS`, comprobaciones `PRAGMA table_info(...)` e índices dedicados (`idx_training_user_session`, `idx_training_user_exercise`, `idx_sessions_user`, `idx_users_google_id`, `idx_barcode_fetched`).
- **Límites y atomicidad:** miniaturas `<= 512 KB`, avatares `<= 256 KB`, caché EAN `<= 30 días / 250 filas`, contraseñas `v2$` PBKDF2 HMAC-SHA256 en `Isolate.run`, y transacciones atómicas para `saveProfile`, `insertTrainingSets`, `createSession`, `cacheBarcode` y `toggleHabitLog`.

---

## Servicios externos, privacidad y conectores

| Conector / módulo | Uso en Helpy | Alcance | Requisito / estado |
| --- | --- | --- | --- |
| `DatabaseHelper` (`SQLite v9`) | Perfiles, comidas, fotos, agua, hábitos, notas/enfoque y entreno | Local | Incluido y operativo |
| `AuthProvider` (`v2$` PBKDF2) | Cuentas locales saladas + Google OAuth opcional | Local / Opcional remoto | Operativo (`HELPY_GOOGLE_CLIENT_ID` opcional) |
| Catálogo base + `FoodRagEngine` | 135 ingredientes + 77 platos compuestos criollos y globales | Local | Incluido y operativo offline |
| `FoodSearchService` | Búsqueda al confirmar y cascada EAN/UPC/Code 128 (`world` -> `pe` -> `es`) | Remoto bajo demanda | Operativo con rate limit 8 req/min |
| `LabelReader` | Escaneo de barras y OCR de tabla nutricional | Local en dispositivo | Permiso de cámara / galería |
| `HealthService` | Pasos y calorías activas (`Health Connect` / `Apple Salud`) | Local / Relojes | Permiso de salud |
| `GeminiService` + `photo-api/` | Segmentación visual de platos en porciones + confirmación editable | Remoto opcional | Requiere `--dart-define=HELPY_PHOTO_API=...` |

---

## Estructura y atribuciones

| Ruta | Contenido |
| --- | --- |
| [`HelpyFlutter/lib/screens/`](HelpyFlutter/lib/screens/) | Pantallas: Diario, Búsqueda, Cámara/Escáner, Confirmación de porción, Hábitos/Enfoque, Entreno/Atlas, Sesión guiada y Perfil/Progreso. |
| [`HelpyFlutter/lib/widgets/`](HelpyFlutter/lib/widgets/) | Sistema Helpy Light/Dark sin degradados, aro calórico/macros, mapa muscular SVG y reproductor anatómico (`HelpyExerciseFigure`). |
| [`HelpyFlutter/lib/models/`](HelpyFlutter/lib/models/) | Modelos de comida, entrenamiento (`MuscleIntensity`), rutinas v2 en 3 fases, hábitos y perfil metabólico. |
| [`HelpyFlutter/lib/providers/`](HelpyFlutter/lib/providers/) | `AppProvider` y `AuthProvider` con invalidación de caches ante cambio de usuario. |
| [`HelpyFlutter/lib/database/`](HelpyFlutter/lib/database/) | Esquema SQLite v9, transacciones atómicas y migraciones seguras. |
| [`HelpyFlutter/lib/services/`](HelpyFlutter/lib/services/) | Catálogo nutricional, RAG peruano/global, cascada de códigos de barras, salud/relojes, OCR y `GeminiService`. |
| [`photo-api/`](photo-api/) | Cloudflare Worker (`worker.mjs`) con presupuesto diario por `DurableObject` y suite `worker.test.mjs`. |
| [`docs/arquitectura-super-app-helpy.md`](docs/arquitectura-super-app-helpy.md) | Ultra-Reporte completo de arquitectura, fisiología y diseño comparado. |

### Licencias de terceros

- **Catálogo nutricional base:** [USDA FoodData Central](https://fdc.nal.usda.gov/) (CC0 1.0) + referencias públicas TPCA CENAN/INS.
- **Productos empaquetados:** [Open Food Facts](https://world.openfoodfacts.org/terms-of-use) (ODbL 1.0).
- **Ejercicios y animaciones:** [`yuhonas/free-exercise-db`](https://github.com/yuhonas/free-exercise-db) (Unlicense), arte vectorial propio de Helpy (29 ejercicios) y poses monocromas adaptadas de [`bryllim/workout-guide`](https://github.com/bryllim/workout-guide) (MIT) / [Everkinetic](https://github.com/everkinetic/data) (CC BY-SA 4.0); ver [LICENSE.txt](HelpyFlutter/assets/exercises/LICENSE.txt).
- **Atlas muscular:** [`react-native-body-highlighter`](https://github.com/HichamELBSI/react-native-body-highlighter) ([MIT](HelpyFlutter/assets/anatomy/LICENSE.txt)).
- **Tipografía:** Manrope ([SIL OFL 1.1](HelpyFlutter/assets/fonts/Manrope-OFL.txt)).
