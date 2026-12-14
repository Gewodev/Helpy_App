<img src="HelpyFlutter/assets/helpy-mark.png" alt="Logo de Helpy" width="72">

# Helpy

[![Compilación Android](https://github.com/Gewodev/Helpy_App/actions/workflows/android.yml/badge.svg?branch=main)](https://github.com/Gewodev/Helpy_App/actions/workflows/android.yml)

Aplicación móvil multiplataforma (Android e iOS) escrita en Flutter para llevar registro privado de **nutrición, hidratación, hábitos, enfoque y entrenamiento de fuerza o en casa**. Toda la información del usuario se almacena localmente por cuenta en **SQLite v9** sin exigir nube ni suscripciones de pago.

[Guía de contribución](CONTRIBUTING.md) · [Incidencias](https://github.com/Gewodev/Helpy_App/issues) · [Pull Requests](https://github.com/Gewodev/Helpy_App/pulls) · [Versiones y Releases](https://github.com/Gewodev/Helpy_App/releases) · [Referencias de interfaz](docs/referencias-de-interfaz.md)

## Qué incluye Helpy

- **Diario nutricional inteligente:** Búsqueda en lista única con catálogo offline (USDA FoodData Central + motor RAG local de platillos compuestos), consulta explícita a Open Food Facts, escaneo de códigos de barras, lectura local de etiquetas nutricionales (ML Kit / Apple Vision), miniaturas privadas y editor ajustable por porción y horario de comida.
- **Estimación por foto opcional (`photo-api/`):** Análisis visual con Gemini Flash-Lite mediante un Worker Cloudflare propio. Solo se habilita al compilar con `HELPY_PHOTO_API` y previo consentimiento explícito; los valores resultantes siempre son editables antes de guardar.
- **Hidratación y actividad diaria:** Seguimiento de vasos de agua, objetivos calóricos y macronutrientes personalizados según meta corporal, junto con conteo de pasos vía Health Connect (Android) o Apple Health (iOS).
- **Hábitos y modo Enfoque:** Recordatorios diarios configurables y temporizador Pomodoro horizontal sin distracciones.
- **Entrenamiento, calentamiento y atlas muscular:** Biblioteca offline de **75 ejercicios** (gimnasio, mancuernas, peso corporal, **planchas, calentamiento dinámico y estiramientos en casa**), cada uno con animación uniforme de **3 cuadros**, mapa anatómico frontal y posterior en alto contraste, carga/recuperación por zona y sistema de niveles de fuerza (`Hierro` a `Simétrico`).
- **Perfil y progreso histórico:** Evolución de peso y estatura, racha de constancia semanal, gestión de cuenta y selector de tema claro / oscuro adaptable.

---

## Instalación y ejecución multiplataforma

Helpy utiliza **Flutter 3.44** y **Dart 3.12**. Las compilaciones nativas están preparadas para **Android** y **iOS**, y la lógica compartida junto con las pruebas unitarias e integración se ejecutan en Windows, macOS y Linux.

### Requisitos previos

- **Comunes:** Git, Flutter 3.44.x (`dart` 3.12.x en `PATH`) y Node.js (solo para probar `photo-api/`).
- **Android (Windows / macOS / Linux):** Java JDK 17, Android SDK (`platform-tools` + build-tools) y un emulador o dispositivo físico con depuración USB. En el entorno de Orca del proyecto, el emulador predeterminado se llama `HelpyDevice`.
- **iOS (macOS):** Xcode actualizado, Command Line Tools, CocoaPods (`sudo gem install cocoapods`) y iOS Simulator (`open -a Simulator`). El archivo [Info.plist](HelpyFlutter/ios/Runner/Info.plist) ya declara `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription` y `NSHealthShareUsageDescription`. Las pruebas en hardware Apple requieren validación en macOS y un dispositivo compatible.

### Puesta en marcha local

```sh
git clone https://github.com/Gewodev/Helpy_App.git
cd Helpy_App/HelpyFlutter
flutter doctor -v
flutter pub get
flutter devices
```

#### Ejecutar o emular en Android

```sh
flutter emulators
flutter emulators --launch HelpyDevice
flutter run
```

> [!TIP]
> Si ya tienes datos en el emulador (`HelpyDevice`), instala compilaciones nuevas encima con `adb install -r build/app/outputs/flutter-apk/app-debug.apk` sin ejecutar `adb uninstall` para conservar intacta la base SQLite local.

#### Ejecutar o emular en iOS (macOS)

```sh
open -a Simulator
cd ios && pod install && cd ..
flutter run -d ios
```

### Worktrees en Orca

1. Importa `Gewodev/Helpy_App` como proyecto en Orca y deja `origin/main` como base predeterminada (o elige `origin/dev` para integrar trabajo nuevo).
2. El archivo [orca.yaml](orca.yaml) ejecuta automáticamente `flutter pub get` dentro de `HelpyFlutter` antes de iniciar al agente.
3. En Windows, utiliza nombres de carpeta y worktree exclusivamente **ASCII** al compilar en modo `--release`, ya que el compilador AOT de Flutter 3.44 puede fallar con rutas que incluyan tildes o caracteres no ASCII.

---

## Flujo de colaboración, ramas y etiquetas

Para que cualquier colaborador pueda instalar el proyecto, emularlo, hacer cambios y publicarlos de forma ordenada sin romper `main`, seguimos el flujo Git basado en `dev`:

```text
  tu-rama (feat/* | fix/* | docs/*)
         │
         ▼  PR revisada + CI Android verde
        dev  (integración y pruebas en emulador)
         │
         ▼  PR de lanzamiento verificada
       main  ──▶  git tag -a vX.Y.Z  ──▶  Release / APK / App Bundle
```

### Nomenclatura de ramas

| Rama / prefijo | Base | Destino | Uso |
| --- | --- | --- | --- |
| `main` | — | Producción | Código estable, verificado y listo para etiquetar lanzamiento. |
| `dev` | `main` | `main` | Rama principal de integración y QA antes de pasar a `main`. |
| `feat/<tema>` | `dev` | `dev` | Nuevas funcionalidades (ej. `feat/estiramientos-casa`). |
| `fix/<tema>` | `dev` | `dev` | Corrección de errores (ej. `fix/overflow-atlas-320dp`). |
| `ui/<tema>` | `dev` | `dev` | Ajustes visuales o de accesibilidad sin cambiar lógica de negocio. |
| `docs/<tema>` | `dev` | `dev` | Actualizaciones de documentación, guías o licencias. |
| `test/<tema>` | `dev` | `dev` | Nuevas pruebas o refuerzo de cobertura existente. |
| `hotfix/<tema>` | `main` | `main` y `dev` | Correcciones críticas sobre una versión ya publicada. |

### Cómo trabajar en una rama nueva (paso a paso)

```sh
# 1. Sincroniza ramas remotas y parte de dev
git fetch origin
git switch dev
git pull --ff-only

# 2. Crea tu rama descriptiva en minúsculas con guiones
git switch -c feat/mi-mejora

# 3. Emula, desarrolla y valida antes de commitear (desde HelpyFlutter/)
dart format lib test
dart analyze --fatal-infos
flutter test --no-pub

# 4. Haz commits claros con Conventional Commits
git add <archivos>
git commit -m "feat(entreno): añadir rutina guiada de movilidad"

# 5. Publica tu rama y abre Pull Request hacia dev
git push -u origin feat/mi-mejora
```

Al abrir la Pull Request en [GitHub](https://github.com/Gewodev/Helpy_App/pulls):

1. Apunta a la rama `dev` (o `main` únicamente para `hotfix/*` o promoción de lanzamiento).
2. Usa prefijos **Conventional Commits** en los mensajes (`feat:`, `fix:`, `docs:`, `refactor:`, `test:`, `chore:`).
3. Enlaza el número de incidencia (`Closes #123`) y adjunta capturas claro/oscuro si modificaste pantallas.
4. Verifica que el workflow [android.yml](.github/workflows/android.yml) termine en verde.

### Etiquetas (Labels) del repositorio

| Etiqueta | Cuándo aplicarla |
| --- | --- |
| `feat` | Nueva pantalla, rutina, métrica o capacidad visible para la persona usuaria. |
| `bug` | Fallo funcional, desbordamiento visual (`RenderFlex overflow`) o cierre inesperado. |
| `ui/ux` | Diseño, tipografía, contraste claro/oscuro, animaciones e ilustraciones anatómicas. |
| `database` | Cambios en esquema SQLite, migraciones, índices o aislamiento por `user_id`. |
| `android` | Gradle, Health Connect, permisos o empaquetado APK / App Bundle. |
| `ios` | Xcode, `Info.plist`, Apple Vision, Apple Health o simulador iOS. |
| `ia-photo` | Worker `photo-api/` o flujo de consentimiento y estimación visual. |
| `docs` | Cambios en `README.md`, `CONTRIBUTING.md`, guías o atribuciones. |
| `test` | Pruebas unitarias, de integración o golden/widget checks. |
| `priority:high` | Bloqueante para lanzamiento o regresión en dispositivos reales. |

---

## Verificación y compilación

Ejecuta estos comandos desde `HelpyFlutter` antes de abrir o aprobar cualquier Pull Request:

```sh
dart format --output=none --set-exit-if-changed lib test
dart analyze --fatal-infos
flutter analyze --no-pub
flutter test --no-pub
flutter build apk --debug
node --check ../photo-api/worker.mjs
node --test ../photo-api/worker.test.mjs
```

### Compilación Release y publicación de versiones

La versión pública se define en [pubspec.yaml](HelpyFlutter/pubspec.yaml) (`version: 1.0.0+1`, formato `<semver>+<buildNumber>`). Para pruebas locales sin alterar el archivo bloqueado, puedes elevar únicamente el código de compilación desde consola (`--build-number=4005`).

```sh
# APK dividido por ABI para medir peso y distribuir por arquitectura
flutter build apk --release --split-per-abi --no-pub

# APK release para emulador x86_64
flutter build apk --release --split-per-abi --target-platform android-x64 --no-pub

# App Bundle firmado para Google Play (requiere variables HELPY_ANDROID_* en entorno)
flutter build appbundle --release
```

Variables de firma admitidas en Gradle (`HELPY_ANDROID_APPLICATION_ID`, `HELPY_ANDROID_KEYSTORE`, `HELPY_ANDROID_STORE_PASSWORD`, `HELPY_ANDROID_KEY_ALIAS`, `HELPY_ANDROID_KEY_PASSWORD`). Consulta la [guía de lanzamiento y etiquetas vX.Y.Z](CONTRIBUTING.md#versiones).

---

## Arquitectura de base de datos local (SQLite v9)

La clase [DatabaseHelper](HelpyFlutter/lib/database/database_helper.dart) gestiona una base SQLite privada y aislada por `user_id`:

- **Integridad y concurrencia:** `PRAGMA foreign_keys = ON`, `PRAGMA busy_timeout = 5000`, modo `WAL` (`PRAGMA journal_mode = WAL` + `PRAGMA synchronous = NORMAL`) y método `checkIntegrity()` (`PRAGMA quick_check`).
- **Tablas principales:** `users`, `sessions`, `profiles`, `weight_logs`, `height_logs`, `food_logs`, `water_logs`, `training_sets`, `barcode_cache`, `habits`, `habit_logs`, `focus_sessions`, `workout_routines` y `app_settings`.
- **Migraciones incrementales v1 → v9:** Totalmente no destructivas mediante `CREATE TABLE IF NOT EXISTS`, comprobaciones `PRAGMA table_info(...)` e índices compuestos para sesiones (`idx_training_user_session`, `idx_training_user_exercise`), sesiones activas (`idx_sessions_user`), OAuth (`idx_users_google_id`) y caducidad de caché (`idx_barcode_fetched`).
- **Seguridad y límites:** Contraseñas hash `v2$` con sal criptográfica aleatoria y estiramiento HMAC-SHA256 de 10 000 iteraciones ejecutado fuera del hilo UI (`Isolate.run`); miniaturas de comida limitadas a `512 KB`, avatares de perfil a `256 KB` y caché de códigos de barras acotada a 30 días o 250 registros.
- **Operaciones atómicas:** `saveProfile`, `insertTrainingSets`, `createSession`, `cacheBarcode`, `saveProfilePhoto` y `toggleHabitLog` se ejecutan dentro de transacciones SQLite (`db.transaction`).

---

## Servicios externos, privacidad e IA opcional

| Servicio | Uso en Helpy | Alcance | Requisito |
| --- | --- | --- | --- |
| SQLite v9 | Perfiles, sesiones, comidas con miniatura, agua, hábitos, enfoque y entreno | Local | Incluido |
| Catálogo USDA + RAG local | Búsqueda offline y desglose de platillos compuestos | Local | Incluido |
| Open Food Facts | Búsqueda explícita al confirmar y consulta por código de barras (caché 30 días) | Remoto | Internet |
| ML Kit / Apple Vision | Escaneo de códigos de barras y OCR local de etiquetas nutricionales | Local | Permiso de cámara/galería |
| Health Connect / Apple Health | Lectura de pasos del día | Local | Permiso de salud |
| Google OAuth | Inicio de sesión opcional (los datos continúan en SQLite local) | Remoto | `HELPY_GOOGLE_CLIENT_ID` |
| Gemini Flash-Lite (`photo-api/`) | Estimación orientativa de porciones e ingredientes visibles | Remoto opcional | `HELPY_PHOTO_API` + consentimiento |

La app funciona de forma íntegra sin configurar claves ni servidores. Para activar la estimación visual opcional:

```sh
flutter run --dart-define=HELPY_PHOTO_API=https://tu-servicio.example/estimate
```

La clave `GEMINI_API_KEY` debe guardarse únicamente como secreto en el Worker de [photo-api](photo-api), nunca en el cliente móvil. Las estimaciones generadas se muestran identificadas como tales y requieren confirmación editable de la persona antes de guardarse.

---

## Estructura del repositorio

| Ruta | Contenido |
| --- | --- |
| `HelpyFlutter/lib/screens/` | Pantallas: diario, captura/escáner, búsqueda, hábitos, enfoque, entrenamiento, atlas y perfil. |
| `HelpyFlutter/lib/widgets/` | Componentes de diseño Helpy, mapa anatómico, emblemas de nivel y reproductor de 3 cuadros. |
| `HelpyFlutter/lib/models/` | Modelos de comida, entrenamiento (75 ejercicios y `MuscleTier`), rutinas, hábitos y perfil. |
| `HelpyFlutter/lib/providers/` | Gestión de estado (`AppProvider`, `AuthProvider`) con cancelación ante cambio de cuenta. |
| `HelpyFlutter/lib/database/` | Persistencia SQLite v9, transacciones, integridad y migraciones no destructivas. |
| `HelpyFlutter/lib/services/` | Catálogo nutricional, RAG local, escaneo, salud y cliente opcional de foto IA. |
| `HelpyFlutter/test/` | Pruebas unitarias, de integración, base de datos, assets y accesibilidad (`320 dp` al `145 %`). |
| `photo-api/` | Cloudflare Worker con control de cuota diaria y pruebas automatizadas (`worker.test.mjs`). |
| `.github/workflows/android.yml` | Integración continua: formato, análisis estático, pruebas, compilación release y chequeo Worker. |

## Atribuciones y licencias

- **Catálogo nutricional offline:** [USDA FoodData Central](https://fdc.nal.usda.gov/) (CC0 1.0 dominio público).
- **Fichas de productos:** [Open Food Facts](https://world.openfoodfacts.org/terms-of-use) (ODbL 1.0).
- **Animaciones de ejercicios (75 movimientos · 3 cuadros):** [bryllim/workout-guide](https://github.com/bryllim/workout-guide/tree/aac599224bb9780305239607ef98540b7e0ce389) (código MIT) y poses originales de [Everkinetic](https://github.com/everkinetic/data) (CC BY-SA 4.0); consulta [LICENSE.txt](HelpyFlutter/assets/exercises/LICENSE.txt).
- **Identificadores base de ejercicios:** [Free Exercise DB](https://github.com/yuhonas/free-exercise-db/tree/eeaaab2f1ce627b2f543fc0ca3f4d7b2c13548d9) (The Unlicense / dominio público).
- **Atlas anatómico frontal y posterior:** [React Native Body Highlighter](https://github.com/HichamELBSI/react-native-body-highlighter) ([licencia MIT](HelpyFlutter/assets/anatomy/LICENSE.txt)).
- **Tipografía:** Manrope ([SIL Open Font License 1.1](HelpyFlutter/assets/fonts/Manrope-OFL.txt)).
