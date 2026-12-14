# Contribuir a Helpy

La instalación completa (Android e iOS), el diagrama de flujo y la arquitectura técnica están documentados en el [README](README.md).

## Ramas

| Rama | Base | Uso |
| --- | --- | --- |
| `main` | — | Rama principal de producción. Contiene cambios revisados, verificados y listos para etiquetar lanzamiento. |
| `dev` | `main` | Rama de integración y pruebas en emulador antes de promover cambios a `main`. |
| `feat/<tema>` | `dev` | Nueva funcionalidad, por ejemplo `feat/busqueda-alimentos` o `feat/estiramientos-casa`. |
| `fix/<tema>` | `dev` | Corrección de error, por ejemplo `fix/escaneo-codigo`. |
| `ui/<tema>` | `dev` | Mejoras de diseño, contraste claro/oscuro o maquetación sin cambios de lógica. |
| `docs/<tema>` | `dev` | Documentación, por ejemplo `docs/instalacion-android`. |
| `test/<tema>` | `dev` | Nuevas pruebas unitarias, de widgets o integración. |
| `hotfix/<tema>` | `main` | Corrección urgente que parte de `main` y se integra de vuelta tanto a `main` como a `dev`. |

Usa nombres en minúsculas con guiones y evita mantener varias ramas abiertas para el mismo cambio.

## Nomenclatura de commits (Conventional Commits)

Escribe commits acotados y descriptivos:

- `feat(alcance): ...` nueva funcionalidad visible o capacidad de negocio.
- `fix(alcance): ...` corrección de fallo o desbordamiento UI.
- `ui(alcance): ...` ajuste visual, tipografía, espaciado o animaciones.
- `perf(alcance): ...` optimización de SQLite, imágenes o renderizado.
- `docs(alcance): ...` actualización de README, guías o licencias.
- `test(alcance): ...` pruebas nuevas o corrección de casos de prueba.
- `chore(alcance): ...` mantenimiento sin cambio funcional en la app.

## Etiquetas (Labels) de GitHub

| Etiqueta | Alcance en Issues y PRs |
| --- | --- |
| `feat` | Nueva característica o pantalla aprobada. |
| `bug` | Fallo reproducible o regresión funcional/visual. |
| `ui/ux` | Interfaz, accesibilidad a `320 dp` / `145 %`, tema claro y oscuro. |
| `database` | Cambios de esquema SQLite, migraciones, índices o aislamiento por cuenta. |
| `android` | Compilación Gradle, Health Connect o APK / App Bundle. |
| `ios` | Xcode, `Info.plist`, Apple Vision, Apple Health o simulador iOS. |
| `ia-photo` | Worker `photo-api/`, privacidad o confirmación editable. |
| `docs` | Documentación de proyecto, contribución y licencias. |
| `test` | Cobertura automatizada y pruebas de regresión. |
| `priority:high` | Fallo crítico o bloqueante para la siguiente versión. |

## Preparar un cambio y abrir Pull Request

Desde la raíz del repositorio, crea tu rama a partir de `dev`:

~~~sh
git fetch origin
git switch dev
git pull --ff-only
git switch -c fix/escaneo-codigo
~~~

1. Haz commits atómicos siguiendo la nomenclatura anterior (ej. `fix(scan): validar códigos EAN antes de consultar Open Food Facts`).
2. Instala las dependencias y ejecuta toda la batería de comprobaciones desde `HelpyFlutter` sin omitir avisos:
   - `dart format --output=none --set-exit-if-changed lib test`
   - `dart analyze --fatal-infos`
   - `flutter analyze --no-pub`
   - `flutter test --no-pub`
   - `node --check ../photo-api/worker.mjs` y `node --test ../photo-api/worker.test.mjs`
3. Si tu cambio afecta la interfaz o Android/iOS, compila (`flutter build apk --debug`) y valida en emulador o simulador sin desinstalar la app previa (`adb install -r`) cuando quieras conservar datos SQLite existentes.
4. Sube tu rama con `git push -u origin <tu-rama>` y abre una Pull Request hacia `dev` vinculando la incidencia, el método de verificación y capturas claro/oscuro.
5. Cuando `dev` acumule cambios verificados y el workflow [android.yml](.github/workflows/android.yml) pase en verde, abre una Pull Request de `dev` hacia `main`. Conserva el historial compartido al integrar estas ramas.

### Checklist obligatorio antes de pedir revisión

- Formato y análisis (`dart format`, `dart analyze --fatal-infos`, `flutter analyze --no-pub`) sin advertencias ni errores.
- Todas las pruebas de `flutter test --no-pub` en verde, incluida verificación a `320 dp` con escala de texto al `145 %` si cambiaste UI.
- Migración SQLite no destructiva si tocaste `DatabaseHelper`, manteniendo compatibilidad con bases previas y aislamiento por `user_id`.
- Ninguna clave API, secreto, dato personal ni archivo temporal dentro del commit (`git status` y `git diff --check` limpios).

Un reporte de error en [Incidencias](https://github.com/Gewodev/Helpy_App/issues/new) debe incluir versión (`pubspec.yaml`), dispositivo o emulador, dimensiones/escala de texto si aplica, pasos para reproducir, resultado esperado y resultado observado.

## Versiones

La versión se define en `HelpyFlutter/pubspec.yaml`, por ejemplo `1.2.0+7`. En el ejemplo, `1.2.0` es la versión visible (SemVer) y `7` es el código interno de compilación (`versionCode`). Incrementa el código de compilación en cada distribución. [Versionado semántico](https://semver.org/lang/es/)

1. Incluye el ajuste de versión y las notas de cambios relevantes en la Pull Request de `dev` hacia `main`.
2. Comprueba que el commit de `main` corresponde exactamente a la compilación verificada.
3. Crea y publica una etiqueta anotada:

~~~sh
git switch main
git pull --ff-only
git tag -a v1.2.0 -m "Helpy 1.2.0"
git push origin v1.2.0
~~~

## Fuentes y atribuciones

| Recurso | Licencia | Uso y referencia fijada |
| --- | --- | --- |
| `bryllim/workout-guide` + `Everkinetic` | MIT (código) / CC BY-SA 4.0 (arte) | Ilustraciones anatómicas de ejercicios de 3 cuadros fijadas al commit `aac599224bb9780305239607ef98540b7e0ce389` |
| `React Native Body Highlighter` | MIT | Geometría del atlas muscular frontal y posterior (`assets/anatomy/atlas.json`) |
| `Free Exercise DB` | The Unlicense | Catálogo base e identificadores compatibles de ejercicios |
| `USDA FoodData Central` | CC0 | Base nutricional offline |
| `Open Food Facts` | ODbL 1.0 | Búsqueda explícita y consulta por código de barras |
| `Manrope` | SIL Open Font License 1.1 | Tipografía local de la aplicación |
