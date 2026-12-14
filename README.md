<img src="HelpyFlutter/assets/helpy-mark.png" alt="Logo de Helpy" width="72">

# Helpy

[![Compilación Android](https://github.com/Gewodev/Helpy_App/actions/workflows/android.yml/badge.svg?branch=main)](https://github.com/Gewodev/Helpy_App/actions/workflows/android.yml)

Diario móvil de nutrición, hidratación y entrenamiento. Registra alimentos y series, ajusta las porciones y consulta tu progreso desde el teléfono.

[Guía de contribución](CONTRIBUTING.md) · [Incidencias](https://github.com/Gewodev/Helpy_App/issues)

[Referencias de interfaz](docs/referencias-de-interfaz.md)

## Qué puedes hacer

- **Registrar tu alimentación.** Busca un alimento, calcula calorías y macronutrientes según la porción o ingresa los datos directamente.
- **Escanear y fotografiar alimentos.** Lee un código de barras con la cámara o escríbelo para consultar Open Food Facts. Puedes leer una tabla nutricional en el dispositivo o guardar una foto desde la cámara o galería junto con los valores que confirmes.
- **Consultar tu progreso.** El diario y las gráficas se construyen a partir de los registros de tu perfil. Las metas de energía y macronutrientes se calculan a partir de los datos que ingresas.
- **Registrar agua y consultar pasos.** La conexión con Health Connect en Android requiere autorización del usuario.
- **Registrar entrenamiento.** Crea una sesión con varios ejercicios, usa las series anteriores como punto de partida y consulta tu historial. La biblioteca incluye demostraciones sin conexión y el mapa anterior y posterior muestra la carga reciente.

## Empezar en Android

Instala Flutter 3.44 con Dart 3.12 y agrega Flutter al `PATH`. En Windows, usa JDK 17 y configura el SDK de Android y el emulador desde Android Studio. [Configuración oficial de Flutter para Android](https://docs.flutter.dev/platform-integration/android/setup)

~~~sh
git clone https://github.com/Gewodev/Helpy_App.git
cd Helpy_App/HelpyFlutter
flutter doctor -v
flutter pub get
flutter devices
flutter run
~~~

Si todavía no hay un dispositivo disponible, ejecuta `flutter emulators` y arranca uno con `flutter emulators --launch <id-del-emulador>`. En el entorno de Orca del proyecto, el emulador se llama **HelpyDevice**. Si aparecen varios dispositivos, usa `flutter run -d <id-del-dispositivo>`.

El registro manual y los datos locales funcionan sin configurar claves. El proyecto incluye el código de iOS. Su compilación y sus permisos requieren validación en macOS y en un dispositivo compatible.

### Worktrees en Orca

Importa el repositorio como proyecto en Orca y deja `origin/main` como base predeterminada. Para empezar un cambio que vaya a `dev`, elige `origin/dev` al crear el worktree. El archivo [orca.yaml](orca.yaml) ejecuta `flutter pub get` en `HelpyFlutter` y espera a que termine antes de iniciar el agente.

En Windows, usa worktrees con nombres ASCII para compilar en modo release. El compilador AOT de Flutter 3.44 puede fallar al leer rutas con tildes.

### Verificar y compilar

Ejecuta estos comandos desde `HelpyFlutter`.

~~~sh
dart analyze --fatal-infos
flutter test
flutter build apk --debug
~~~

Para medir el tamaño de una distribución, ejecuta `flutter build apk --release --split-per-abi`. Consulta el APK de la arquitectura del dispositivo en `build/app/outputs/flutter-apk/`. Para compilar un APK release para un emulador x86_64, usa `flutter build apk --release --split-per-abi --target-platform android-x64`.

Para una distribución firmada, configura `HELPY_ANDROID_APPLICATION_ID`, `HELPY_ANDROID_KEYSTORE`, `HELPY_ANDROID_STORE_PASSWORD`, `HELPY_ANDROID_KEY_ALIAS` y `HELPY_ANDROID_KEY_PASSWORD` como variables del entorno de compilación. Genera el App Bundle con `flutter build appbundle --release`. [Distribución Android con Flutter](https://docs.flutter.dev/deployment/android)

## Servicios y almacenamiento

| Servicio | Uso en Helpy | Requisito |
| --- | --- | --- |
| SQLite | Guarda perfiles, sesiones, alimentos con miniaturas opcionales, agua, peso y entrenamiento en el dispositivo. La caché de productos por código de barras dura hasta 30 días. | Local |
| Catálogo base de USDA FoodData Central | Ofrece alimentos comunes para iniciar una búsqueda sin conexión. | Local |
| Open Food Facts | Consulta códigos de barras y añade coincidencias por nombre al confirmar la búsqueda. La aplicación limita y almacena temporalmente las consultas por nombre. | Internet |
| ML Kit y Apple Vision | Detectan códigos de barras en el dispositivo. ML Kit también reconoce texto de etiquetas de una columna con valores por 100 g o 100 ml. | Cámara o imagen y permisos del sistema |
| Health Connect y Apple Health | Leen pasos cuando la plataforma y los permisos lo permiten. Apple Health queda pendiente de validación. | Permiso de salud |
| Google OAuth | Habilita el acceso con Google en compilaciones configuradas para ello. Los registros siguen en el dispositivo. | OAuth y `HELPY_GOOGLE_CLIENT_ID` |
| Gemini 3.1 Flash-Lite | Identifica ingredientes visibles y estima su peso. Helpy calcula los totales con el catálogo local. | Worker HTTPS opcional |

El catálogo inicial utiliza datos de [USDA FoodData Central](https://fdc.nal.usda.gov/). Las fichas de productos proceden de [Open Food Facts](https://world.openfoodfacts.org/terms-of-use). Los identificadores y las dos posiciones ilustradas de cada uno de los 24 ejercicios proceden de [Free Exercise DB](https://github.com/yuhonas/free-exercise-db/tree/eeaaab2f1ce627b2f543fc0ca3f4d7b2c13548d9) y mantienen su [licencia](HelpyFlutter/assets/exercises/LICENSE.txt). Los trazados del atlas provienen de [React Native Body Highlighter](https://github.com/HichamELBSI/react-native-body-highlighter) y conservan su [licencia MIT](HelpyFlutter/assets/anatomy/LICENSE.txt). Plus Jakarta Sans se distribuye bajo su [licencia OFL](HelpyFlutter/assets/fonts/OFL.txt).

### Estimación por foto

La app funciona con el escaneo de códigos y etiquetas locales de forma predeterminada. Para activar la estimación por foto, configura primero el Worker de [photo-api](photo-api). El servicio aplica un límite por origen y un presupuesto global de 12 solicitudes al día por defecto. Guarda `GEMINI_API_KEY` únicamente como secreto del Worker y configura su URL HTTPS en Flutter.

~~~sh
flutter run --dart-define=HELPY_PHOTO_API=https://tu-servicio.example/estimate
~~~

En la revisión puedes ajustar la porción antes de guardar. La detección está limitada a los ingredientes del catálogo incluido. [Precios y nivel gratuito de Gemini](https://ai.google.dev/gemini-api/docs/pricing)

## Estructura

| Ruta | Contenido |
| --- | --- |
| `HelpyFlutter/lib/screens/` | Diario, captura, progreso, entrenamiento y perfil. |
| `HelpyFlutter/lib/providers/` | Estado del perfil, la sesión y el diario. |
| `HelpyFlutter/lib/database/` | Persistencia y migraciones de SQLite. |
| `HelpyFlutter/lib/services/` | Catálogo, escaneo, pasos y estimación opcional. |
| `HelpyFlutter/test/` | Pruebas de Flutter. |
| `photo-api/` | Estimación por foto con presupuesto de solicitudes. |

El flujo de ramas, revisiones, versiones y reportes está en la [guía de contribución](CONTRIBUTING.md).
