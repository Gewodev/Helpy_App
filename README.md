<div align="center">
  <img src="HelpyFlutter/assets/helpy-mark.png" width="80" alt="Isotipo de Helpy">
  <h1>Helpy</h1>
  <p>Diario privado de nutrición, hábitos y entrenamiento.</p>
  <a href="https://github.com/Gewodev/Helpy_App/actions/workflows/android.yml"><img src="https://github.com/Gewodev/Helpy_App/actions/workflows/android.yml/badge.svg?branch=main" alt="Verificación Android"></a>
  <a href="https://github.com/Gewodev/Helpy_App/actions/workflows/web.yml"><img src="https://github.com/Gewodev/Helpy_App/actions/workflows/web.yml/badge.svg?branch=main" alt="Web Deploy"></a>
  <a href="https://gewodev.github.io/Helpy_App/"><img src="https://img.shields.io/badge/Web%20App-Live-brightgreen" alt="Web App"></a>
</div>

## 🚀 Demo en línea
**App web funcional**: https://gewodev.github.io/Helpy_App/

La versión web se despliega automáticamente desde `main` en cada push via GitHub Actions. Funciona para pruebas unitarias, colaboración en tiempo real y validación de flujos sin instalar la app nativa.

---

## Qué puedes hacer

- **Diario nutricional**: registrar comidas por búsqueda, foto, código de barras o lectura de etiquetas (OCR). Revisa y ajusta cantidades e ingredientes antes de guardar.
- **Catálogo offline + online**: 77 platos peruanos compuestos (RAG local) + USDA/TPCA + cascada 4 niveles OpenFoodFacts (world → pe → es → OCR).
- **Hábitos y Enfoque**: crear hábitos con icono/color/meta semanal/recordatorio; Pomodoro + bloc de notas persistente.
- **Entrenamiento**: sesiones guiadas (calentamiento · principal · estiramiento), 1RM Epley, mapa muscular interactivo anterior/posterior, intensidad semanal con curva de recuperación exponencial.
- **Modo adolescente (16-18 años)**: hábitos y actividad sin metas automáticas de peso/calorías.
- **Privacidad total**: SQLite v10 local (14 tablas, WAL, aislamiento por `user_id`). Supabase opcional para backup privado (RLS) y auth con códigos email 6 dígitos.
- **IA fotográfica opcional**: Worker Cloudflare + Gemini 3.5 Flash-Lite → JSON schema estricto → aritmética determinista en cliente (`calculatePhotoNutrition`). Sin API keys en la app.

---

## Ejecutar en Android

**Requisitos**: Flutter 3.44, Java 17, Android SDK. Emulador o dispositivo físico. Node.js 24 + pnpm para verificar el Worker.

```sh
cd HelpyFlutter
flutter pub get --enforce-lockfile
flutter run
```

SQLite conserva los registros en el dispositivo. Para actualizar una instalación existente: mismo `applicationId`, misma firma, `versionCode` mayor. `adb install -r <archivo.apk>` preserva los datos.

---

## Cuentas y copia privada (Supabase opcional)

Flutter habilita Supabase solo si recibe `SUPABASE_URL` y `SUPABASE_PUBLISHABLE_KEY` (valores públicos). Sin ellos, usa perfiles 100% locales.

1. Crea `HelpyFlutter/.env.local` (ignorado por Git):
   ```dotenv
   SUPABASE_URL=https://<project-ref>.supabase.co
   SUPABASE_PUBLISHABLE_KEY=sb_publishable_...
   ```

2. En Supabase de prueba: aplica la [migración](supabase/migrations/20261214000000_private_helpy_backups.sql) y las [plantillas de correo](supabase/templates/) (verificación y recuperación con códigos de 6 dígitos). Para local: `supabase start` (Docker/Podman) y usa `supabase status`.

3. Ejecuta: `flutter run --dart-define-from-file=.env.local` desde `HelpyFlutter`.

4. En **Perfil → Guardar copia privada**: respalda tus registros, medidas y preferencias de entrenamiento. En dispositivo nuevo: **Recuperar mi copia privada** durante onboarding. La copia es manual, excluye fotos, y cada cuenta accede solo a la suya. Al enlazar perfil previo, usa mismo correo y contraseña local si aplica.

> Antes de desplegar a producción: revisa tablas y config actual. La migración añade tabla privada con RLS. Email requiere SMTP propio en plan gratuito. [Guía Supabase](https://supabase.com/docs/guides/getting-started/quickstarts/flutter)

---

## Pipeline foto → IA (Worker Cloudflare)

```mermaid
flowchart LR
    A[Captura ≤960px JPEG/PNG] --> B[Worker Cloudflare /estimate]
    B --> C[Gemini 3.5 Flash-Lite + schema JSON]
    C --> D[ingredients[]: {id, grams, confidence}]
    D --> E[calculatePhotoNutrition en cliente]
    E --> F[FoodEditor: hero calórico + slider + desglose ingredientes]
    F --> G[Guardar en SQLite local]
```

**Seguridad**: `GEMINI_API_KEY` solo en Worker (secreto). `DailyBudget` (DurableObject) + `CLIENT_RATE` (rate limit por IP). Sin `--dart-define=HELPY_PHOTO_API`, la app usa cámara + OCR local sin red.

Configura el Worker: [photo-api/README.md](photo-api/README.md)

---

## Verificación y firma

```sh
cd HelpyFlutter
dart format --output=none --set-exit-if-changed lib test
dart analyze --fatal-infos
flutter test --no-pub
```

Worker tests (desde raíz):
```sh
node --test photo-api/worker.test.mjs
```

**Build Android release**:
```sh
flutter build apk --release --split-per-abi --build-number=<N>
flutter build appbundle --release --build-number=<N>
# Con Supabase:
flutter build apk --release --split-per-abi --dart-define-from-file=.env.local --build-number=<N>
```

APK en `HelpyFlutter/build/app/outputs/flutter-apk/`, AAB en `HelpyFlutter/build/app/outputs/bundle/release/`.

**iOS** (macOS + Xcode):
```sh
flutter build ios --release --no-codesign --dart-define-from-file=.env.local
```
Verifica hashes de modelos ML Kit. GitHub Actions compila `main` y publica binario sin firma. TestFlight/App Store requieren equipo de firma Apple. [iOS workflow](https://github.com/Gewodev/Helpy_App/actions/workflows/ios.yml)

---

## CI/CD — GitHub Actions

| Workflow | Trigger | Qué hace |
|----------|---------|----------|
| **Android** | push/PR `main`, `dev` | `flutter test`, `flutter build apk --release`, `node --test photo-api/worker.test.mjs` |
| **iOS** | push/PR `main`, `dev` | `flutter build ios --release --no-codesign`, verifica ML Kit bundles |
| **Web (GitHub Pages)** | push `main` + `workflow_dispatch` | `flutter build web --base-href "/Helpy_App/"` → deploy a `https://gewodev.github.io/Helpy_App/` |

Todos los workflows corren `dart format`, `dart analyze --fatal-infos`, `flutter test --no-pub` antes de build.

---

## Colaborar

- `main` = rama estable (protegida). `dev` = integra cambios en revisión.
- Crea rama de trabajo desde `main` o `dev`, verifica el flujo afectado, abre PR con explicación y evidencia (capturas, logs, tests).
- [Guía de contribución](CONTRIBUTING.md) · [Arquitectura](docs/arquitectura-super-app-helpy.md) · [Catálogo nutricional](docs/catalogo-nutricional.md) · [Auditoría técnica](docs/auditoria-integraciones.md)

---

## Estructura del repositorio

| Ruta | Contenido |
|------|-----------|
| `HelpyFlutter/lib` | Pantallas, providers, DB, modelos, servicios, tema, widgets |
| `HelpyFlutter/test` | 82 tests: UI, persistencia, nutrición, entrenamiento, integraciones |
| `photo-api` | Worker Cloudflare (TypeScript/JS) + tests Node.js |
| `supabase` | Migración backup privado + plantillas email |
| `docs` | Arquitectura, catálogo, referencias UI, auditoría |
| `.github/workflows` | CI: Android, iOS, Web (GitHub Pages) |

---

## Licencias y atribuciones

- **Datos**: USDA FoodData Central (dominio público), TPCA CENAN Perú (pública INS), Open Food Facts (ODbL 1.0).
- **Ejercicios**: `yuhonas/free-exercise-db` (Unlicense/CC0) — 100 ejercicios con variantes biomecánicas.
- **Arte anatómico**: `HichamELBSI/react-native-body-highlighter` (MIT) — atlas anterior/posterior SVG; `bryllim/workout-guide` + `everkinetic/data` (CC BY-SA 4.0) — 387 WebP con atribución en `assets/exercises/LICENSE.txt`.
- **Tipografía**: Manrope (OFL).
- **Código propio**: MIT (salvo indicado).