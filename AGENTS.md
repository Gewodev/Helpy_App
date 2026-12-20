# Helpy — reglas para agentes (Antigravity, Claude Code, OpenCode, Codex)

## 1. Graphify primero (obligatorio, 100 % local)
Antes de abrir código fuente o editar, consulta el grafo si la pregunta cruza archivos:

| Necesidad | Comando |
|---|---|
| Mapa general | leer `graphify-out/GRAPH_REPORT.md` (solo secciones necesarias) |
| Pregunta de flujo | `graphify query "<pregunta>" --budget 500` |
| Símbolo y vecinos | `graphify explain "<Simbolo>"` |
| Camino A→B | `graphify path "A" "B"` |
| Tras editar | `graphify update .` (AST, sin LLM, coste 0) |

- Luego abre **solo** el rango de líneas indicado (`src=... loc=L123`).
- Archivo ya conocido o texto literal: `git grep -n "texto" -- HelpyFlutter/lib` y rango de líneas; sin grafo.
- Frescura: el reporte indica `Built from commit`; si difiere de `git rev-parse HEAD`, ejecuta `graphify update .`.
- Prohibido: `graphify extract` (pasada semántica LLM), Graphify cloud, `repository_id` remoto.
- Hooks instalados: `post-commit`, `post-checkout`, `post-merge`, `post-rewrite` reconstruyen el grafo.
- `graphify-out/` no se versiona. Exclusiones en `.graphifyignore`.

## 2. Mapa del proyecto
- `HelpyFlutter/` — app Flutter (Android/iOS/web). Estado: `lib/providers/app_provider.dart` (hub, 71 referencias), `auth_provider.dart`.
  - Persistencia: `lib/database/database_helper.dart` (SQLite; conservar datos con `adb install -r`, nunca desinstalar).
  - Modelos: `lib/models/` (`training_set`, `user_profile`, `habit`, `food_log`, `workout_routine`).
  - Pantallas: `lib/screens/` (`home`, `main_shell`, `onboarding`, `training`, `workout`, `habits`, `focus`, `nutrition_camera`, `scan`, `food_editor`, `search`, `profile`, `progress`).
  - Servicios: `food_search_service`, `food_rag_engine`, `gemini_service`, `label_reader`, `health_service`.
  - Tests: `HelpyFlutter/test/` (`widget_test`, `services_integration_test`, `persistence_provider_test`, `nutrition_test`, `cloud_auth_test`, `activity_ui_test`).
- `photo-api/` — Cloudflare Worker de estimación por foto (`worker.mjs`, tests `worker.test.mjs`).
- `supabase/` — migraciones (backups privados, cuota de fotos), edge function `analyze-food`, plantillas de correo.
- `.github/workflows/` — CI (tests Worker, deploy web a GitHub Pages).

## 3. Reglas de trabajo
- Respuestas en español, concisas; diffs, no archivos completos.
- Flutter: `flutter test --no-pub` y `flutter analyze` antes de cerrar tareas. JS/TS: solo `pnpm`.
- Android: subir `--build-number` sobre el instalado; instalar con `adb install -r`.
- Sin push, deploy ni Git destructivo sin confirmación explícita.
- Nunca leer `.env`, `supabase/.temp/`, lockfiles ni `build/`.

## 4. Entorno con proxy (Orca/Antigravity)
- `flutter test` falla con `WebSocketException ... 403`: ejecutar con `$env:NO_PROXY='localhost,127.0.0.1'`.
- `git fetch` falla con `SEC_E_UNTRUSTED_ROOT`: `git -c http.sslBackend=openssl fetch origin` (usa el CA de `GIT_SSL_CAINFO`; nunca desactivar `sslVerify`).
- Grafo: los archivos sin extractor (`AndroidManifest.xml`, `.toml`, `.yaml` de config) se buscan con `git grep`.
