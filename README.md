<div align="center">
  <img src="HelpyFlutter/assets/helpy-mark.png" alt="Isotipo circular de Helpy" width="88" height="88">
  <h1>Helpy</h1>
  <p>Diario de nutrición y entrenamiento</p>
  <a href="https://github.com/Gewodev/Helpy_App/actions/workflows/android.yml"><img src="https://github.com/Gewodev/Helpy_App/actions/workflows/android.yml/badge.svg?branch=main" alt="Verificación de Android en main"></a>
</div>

[Arranque local](#arranque-local) · [Contribuir](CONTRIBUTING.md) · [Incidencias](https://github.com/Gewodev/Helpy_App/issues) · [Auditoría técnica](docs/auditoria-integraciones.md)

Helpy reúne tu diario de comidas, el progreso y las sesiones de fuerza en una app Flutter en español. El diario y el entrenamiento guardan sus datos en el dispositivo y funcionan sin conexión. La consulta de productos empaquetados y las integraciones opcionales requieren internet.

## Funciones

| Área | Qué encontrarás |
| --- | --- |
| Diario | Calorías restantes, macronutrientes, hidratación y comidas con foto, hora y porción. El botón central **+** reúne los métodos de registro. |
| Captura | Cámara, galería, lector de códigos, OCR de etiquetas y entrada manual. Puedes revisar y ajustar el alimento antes de guardarlo. |
| Entrenamiento | Sesiones con varios ejercicios, serie previa, peso, repeticiones, descanso, biblioteca ilustrada y atlas muscular anterior y posterior. |
| Progreso y perfil | Gráficos de energía, peso e hidratación, edición de metas y conexión de pasos con Health Connect o Apple Salud. |

El [documento de referencias](docs/referencias-de-interfaz.md) recoge los patrones de interacción y los orígenes de los recursos.

## Arranque local

Usa **Flutter 3.44**, **Dart 3.12** y **JDK 17**. Para Android necesitas el SDK y un dispositivo o emulador. [Configuración oficial de Flutter para Android](https://docs.flutter.dev/platform-integration/android/setup)

~~~sh
git clone https://github.com/Gewodev/Helpy_App.git
cd Helpy_App/HelpyFlutter
flutter doctor -v
flutter pub get --enforce-lockfile
flutter devices
flutter run
~~~

El primer arranque permite crear una cuenta local sin claves externas. Si Flutter encuentra varios dispositivos, usa `flutter run -d <id-del-dispositivo>`. Para iniciar un emulador, consulta `flutter emulators` y usa `flutter emulators --launch <id-del-emulador>`. El emulador de desarrollo de Orca se llama **HelpyDevice**.

### Worktrees en Orca

Importa el repositorio como proyecto. Usa `origin/main` para preparar una versión estable o `origin/dev` para un cambio que vaya a revisión. El archivo [orca.yaml](orca.yaml) ejecuta `flutter pub get` dentro de `HelpyFlutter` al preparar el worktree. En Windows, usa un nombre de worktree sin tildes para compilar APK release con Flutter 3.44.

### Verificación antes de una pull request

Ejecuta desde `HelpyFlutter`.

~~~sh
dart format --output=none --set-exit-if-changed lib test
dart analyze --fatal-infos
flutter test --no-pub
flutter build apk --debug
~~~

La [guía para colaboradores](CONTRIBUTING.md) explica el flujo `dev → main`, las etiquetas y qué evidencia adjuntar al cambiar una pantalla, una integración o una migración.

### Distribución Android

~~~sh
flutter build apk --release --split-per-abi
~~~

Los APK por arquitectura se generan en `HelpyFlutter/build/app/outputs/flutter-apk/`. Para probar una actualización sobre el mismo dispositivo, usa el mismo identificador y la misma firma, y un código de versión compatible. Usa `adb install -r` con el APK firmado para conservar los datos locales.

Para una distribución firmada, usa las variables `HELPY_ANDROID_APPLICATION_ID`, `HELPY_ANDROID_KEYSTORE`, `HELPY_ANDROID_STORE_PASSWORD`, `HELPY_ANDROID_KEY_ALIAS` y `HELPY_ANDROID_KEY_PASSWORD`, y genera el App Bundle con `flutter build appbundle --release`. iOS requiere validación y firma en macOS. [Distribución Android con Flutter](https://docs.flutter.dev/deployment/android)

## Servicios y datos

| Componente | Uso |
| --- | --- |
| SQLite v6 | Perfiles y sesiones locales, comidas con miniaturas, hidratación, peso, entrenamiento y datos de hábitos. |
| Catálogo local de USDA | Coincidencias de alimentos comunes mientras escribes, incluso sin conexión. |
| Open Food Facts | Productos por nombre y código de barras. La consulta por nombre se confirma desde el buscador y la caché de códigos dura hasta 30 días. |
| ML Kit y Apple Vision | Escaneo de códigos en el teléfono. ML Kit reconoce etiquetas de una columna por 100 g o 100 ml. |
| Health Connect y Apple Salud | Pasos con permiso del sistema. La validación de iOS queda pendiente. |
| Google OAuth | Acceso opcional con `HELPY_GOOGLE_CLIENT_ID`. Los diarios permanecen en el dispositivo. |
| Cloudflare Worker y Gemini | Estimación visual opcional. La app muestra el dominio al pedir consentimiento y calcula los totales con el catálogo local. |

### Estimación opcional por foto

Configura el [Worker de fotos](photo-api/README.md) y guarda `GEMINI_API_KEY` como secreto del servidor. El presupuesto global predeterminado es de 12 consultas al día. Pasa la URL HTTPS al compilar.

~~~sh
flutter run --dart-define=HELPY_PHOTO_API=https://tu-servicio.example/estimate
~~~

Las cantidades y los valores estimados son editables antes de guardar. Sin configurar el Worker, la cámara y la galería permiten registrar la foto junto con valores ingresados en el dispositivo.

### Fuentes y licencias

- Datos nutricionales de [USDA FoodData Central](https://fdc.nal.usda.gov/) y fichas de [Open Food Facts](https://world.openfoodfacts.org/terms-of-use).
- Demostraciones de [Free Exercise DB](https://github.com/yuhonas/free-exercise-db/tree/eeaaab2f1ce627b2f543fc0ca3f4d7b2c13548d9). [Licencia local](HelpyFlutter/assets/exercises/LICENSE.txt)
- Contornos del [atlas React Native Body Highlighter](https://github.com/HichamELBSI/react-native-body-highlighter). [Licencia MIT](HelpyFlutter/assets/anatomy/LICENSE.txt)
- Tipografía Manrope. [Licencia OFL](HelpyFlutter/assets/fonts/Manrope-OFL.txt)

## Estructura del repositorio

| Ruta | Contenido |
| --- | --- |
| [HelpyFlutter/lib](HelpyFlutter/lib) | Pantallas, estado, SQLite y servicios de la app. |
| [HelpyFlutter/test](HelpyFlutter/test) | Pruebas de interfaz, persistencia, nutrición e integraciones. |
| [photo-api](photo-api) | Worker de estimación visual y sus pruebas. |
| [docs](docs) | Referencias de interfaz y auditoría técnica. |
| [.github/workflows](.github/workflows) | Formato, análisis, pruebas Flutter y compilación Android. |
