<div align="center">
  <img src="HelpyFlutter/assets/helpy-mark.png" width="80" alt="Isotipo de Helpy">
  <h1>Helpy</h1>
  <p>Diario privado de nutrición, hábitos y entrenamiento.</p>
  <a href="https://github.com/Gewodev/Helpy_App/actions/workflows/android.yml"><img src="https://github.com/Gewodev/Helpy_App/actions/workflows/android.yml/badge.svg?branch=main" alt="Verificación Android"></a>
</div>

## Qué puedes hacer

- Registrar comidas por búsqueda, foto, código de barras o lectura de etiquetas. Revisa cantidades e ingredientes antes de guardar.
- Consultar alimentos peruanos y preparaciones sin conexión. El catálogo base ocupa poco espacio y Open Food Facts amplía la búsqueda de productos en línea. [Fuentes y actualización del catálogo](docs/catalogo-nutricional.md)
- Registrar pasos, hidratación, hábitos y sesiones de enfoque. Entrenar con rutinas, series, cargas, descansos y un mapa muscular interactivo.
- Elegir varios deportes, frecuencia semanal y equipo al configurar el perfil. Entreno utiliza esos datos para sugerir ejercicios compatibles y mantiene disponible la biblioteca completa.
- Usar el plan de 16 a 18 años para registrar actividad y hábitos de alimentación y descanso, con metas acordes a esa etapa.

Las cifras del diario y el gasto por ejercicio son estimaciones. El modo adolescente se centra en hábitos y evita metas automáticas de peso y calorías. Las rutinas para adultos permiten ajustar carga, repeticiones y descanso de acuerdo con el equipo disponible. [Bienestar adolescente, AAP](https://publications.aap.org/pediatrics/article/153/3/e2023065480/196676/) · [Entrenamiento de fuerza para adultos, ACSM](https://pmc.ncbi.nlm.nih.gov/articles/PMC12965823/)

## Ejecutar en Android

Requisitos de desarrollo: Flutter 3.44, Java 17 y Android SDK. Usa un emulador o un dispositivo conectado. Node.js 24 y pnpm sirven para verificar el Worker.

```sh
cd HelpyFlutter
flutter pub get --enforce-lockfile
flutter run
```

SQLite conserva los registros en el dispositivo. Si pruebas una actualización de una instalación existente, conserva el identificador, el certificado y un número de compilación mayor. `adb install -r <archivo.apk>` actualiza la instalación conservando sus datos.

## Cuentas y copia privada

Flutter habilita Supabase cuando recibe `SUPABASE_URL` y `SUPABASE_PUBLISHABLE_KEY`. Son valores públicos del proyecto. La compilación sin esas variables utiliza perfiles locales.

1. Crea `HelpyFlutter/.env.local`, ignorado por Git, con el formato siguiente.

   ```dotenv
   SUPABASE_URL=https://<project-ref>.supabase.co
   SUPABASE_PUBLISHABLE_KEY=sb_publishable_...
   ```

2. En un entorno Supabase de prueba, aplica la [migración](supabase/migrations/20261214000000_private_helpy_backups.sql) y las [plantillas de correo](supabase/templates/). El registro y la recuperación usan códigos de seis dígitos. Para probar todo localmente, ejecuta `supabase start` desde la raíz con Docker o Podman y usa los valores de `supabase status`.
3. Ejecuta `flutter run --dart-define-from-file=.env.local` desde `HelpyFlutter`.
4. Desde Perfil, guarda una copia privada de tus registros, medidas y preferencias de entrenamiento. En un dispositivo nuevo, elige **Recuperar mi copia privada** durante el onboarding. La copia es manual y excluye fotos. Cada cuenta solo puede acceder a su copia. Al enlazar un perfil previo, usa el mismo correo y, cuando corresponda, la contraseña local para conservar su historial.

Antes de desplegar a un proyecto alojado, revisa sus tablas y configuración actuales. La migración añade una tabla privada con RLS. La configuración de correo incluye verificación, recuperación y Google deshabilitado. Previsualiza las migraciones con `supabase db push --dry-run` y revisa los ajustes del proyecto antes de aplicar cambios. [Guía de Supabase](https://supabase.com/docs/guides/getting-started/quickstarts/flutter)

El registro de la compilación conectada crea la cuenta en Supabase. Las plantillas con códigos requieren un proveedor SMTP propio si usas el plan gratuito alojado. Los perfiles locales previos se pueden conectar desde Perfil cuando esté disponible el correo. [SMTP de Supabase](https://supabase.com/docs/guides/auth/auth-smtp)

## Verificación y firma

```sh
cd HelpyFlutter
dart format --output=none --set-exit-if-changed lib test
dart analyze --fatal-infos
flutter test --no-pub
```

Desde la raíz, ejecuta `node --test photo-api/worker.test.mjs` para probar el Worker. La detección por foto de Gemini está preparada para un entorno interno autorizado. La app para público mixto ofrece cámara con registro local y mantiene código de barras y OCR disponibles. [Configuración y cuota del Worker](photo-api/README.md)

Para distribuir Android, usa el identificador y el certificado ya registrados si vas a actualizar una publicación existente. Carga `HELPY_ANDROID_APPLICATION_ID`, `HELPY_ANDROID_KEYSTORE`, `HELPY_ANDROID_STORE_PASSWORD`, `HELPY_ANDROID_KEY_ALIAS` y `HELPY_ANDROID_KEY_PASSWORD` en el entorno de compilación. Mantén la clave y sus contraseñas fuera del repositorio. [Guía de firma Android](https://docs.flutter.dev/deployment/android)

```sh
flutter build apk --release --split-per-abi --build-number=<N>
flutter build appbundle --release --build-number=<N>
```

Para incluir Supabase, añade `--dart-define-from-file=.env.local`. El APK se genera en `HelpyFlutter/build/app/outputs/flutter-apk/` y el AAB en `HelpyFlutter/build/app/outputs/bundle/release/`.

En macOS con Xcode, `flutter build ios --release --no-codesign` verifica la compilación para iPhone. El proyecto comprueba los hashes de los modelos de ML Kit. GitHub Actions usa las variables públicas `SUPABASE_URL` y `SUPABASE_PUBLISHABLE_KEY` del repositorio para compilar `main` y publica el binario sin firma para revisión. Instalar en un iPhone o distribuir por TestFlight requiere un equipo de firma y un perfil de aprovisionamiento de Apple. [Compilación iOS en GitHub Actions](https://github.com/Gewodev/Helpy_App/actions/workflows/ios.yml)

## Colaborar

`main` es la rama estable y `dev` reúne cambios en revisión. Crea una rama de trabajo, verifica el flujo afectado y abre un PR con una explicación y evidencia de las pruebas. [Guía de contribución](CONTRIBUTING.md) · [Arquitectura](docs/arquitectura-super-app-helpy.md) · [Catálogo](docs/catalogo-nutricional.md)
