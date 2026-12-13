<img src="HelpyFlutter/assets/helpy-mark.png" alt="Logo de Helpy" width="72">

# Helpy

Diario móvil de nutrición e hidratación. Registra lo que comes, ajusta las porciones y consulta tu progreso desde el teléfono.

[Guía de contribución](CONTRIBUTING.md) · [Incidencias](https://github.com/Gewodev/Helpy_App/issues)

## Qué puedes hacer

- **Registrar tu alimentación.** Busca un alimento, calcula calorías y macronutrientes según la porción o ingresa los datos directamente.
- **Escanear productos.** Lee un código de barras con la cámara o escríbelo para consultar Open Food Facts. Si tienes la tabla nutricional, puedes intentar leerla en el dispositivo y revisar los valores antes de guardar.
- **Consultar tu progreso.** El diario y las gráficas se construyen a partir de los registros de tu perfil. Las metas de energía y macronutrientes se calculan a partir de los datos que ingresas.
- **Registrar agua y consultar pasos.** La conexión con Health Connect en Android requiere autorización del usuario.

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

### Verificar y compilar

Ejecuta estos comandos desde `HelpyFlutter`.

~~~sh
dart analyze
flutter test
flutter build apk --debug
~~~

Para medir el tamaño de una distribución, ejecuta `flutter build apk --release --split-per-abi`. Consulta el APK de la arquitectura del dispositivo en `build/app/outputs/flutter-apk/`. La publicación en Play Store requiere preparar la firma de distribución y generar el App Bundle con `flutter build appbundle --release`. [Distribución Android con Flutter](https://docs.flutter.dev/deployment/android)

## Servicios y almacenamiento

| Servicio | Uso en Helpy | Requisito |
| --- | --- | --- |
| SQLite | Guarda perfiles, sesiones, alimentos, agua y peso en el dispositivo. Los registros se consultan por perfil. | Local |
| Catálogo base de USDA FoodData Central | Ofrece alimentos comunes para iniciar una búsqueda sin conexión. | Local |
| Open Food Facts | Busca productos por código de barras o por nombre y consulta su información nutricional. | Internet |
| ML Kit y Apple Vision | Detectan códigos de barras en el dispositivo. ML Kit también reconoce texto de etiquetas con valores por 100 g o 100 ml. | Cámara o imagen y permisos del sistema |
| Health Connect y Apple Health | Leen pasos cuando la plataforma y los permisos lo permiten. Apple Health queda pendiente de validación. | Permiso de salud |
| Google OAuth | Habilita el acceso con Google en compilaciones configuradas para ello. Los registros siguen en el dispositivo. | Configuración OAuth |
| Gemini Flash-Lite | Estima el contenido de un plato a partir de una foto, mediante un servicio HTTPS opcional. | Backend configurado |

El catálogo inicial utiliza datos de [USDA FoodData Central](https://fdc.nal.usda.gov/). Las fichas de productos proceden de [Open Food Facts](https://world.openfoodfacts.org/terms-of-use).

### Estimación por foto

Activa la opción de estimación de platos configurando una URL HTTPS para el servicio. La clave de Gemini se guarda en el servidor.

~~~sh
flutter run --dart-define=HELPY_PHOTO_API=https://tu-servicio.example/analizar
~~~

Las estimaciones se revisan antes de guardarlas. Escanear códigos, leer etiquetas y registrar alimentos manualmente prescinde de llamadas a Gemini.

## Estructura

| Ruta | Contenido |
| --- | --- |
| `HelpyFlutter/lib/screens/` | Diario, captura, progreso y perfil. |
| `HelpyFlutter/lib/providers/` | Estado del perfil, la sesión y el diario. |
| `HelpyFlutter/lib/database/` | Persistencia y migraciones de SQLite. |
| `HelpyFlutter/lib/services/` | Catálogo, escaneo, pasos y estimación opcional. |
| `HelpyFlutter/test/` | Pruebas de Flutter. |

El flujo de ramas, revisiones, versiones y reportes está en la [guía de contribución](CONTRIBUTING.md).
