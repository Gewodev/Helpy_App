## Resumen

Describe de forma concisa qué problema resuelve o qué mejora aporta este Pull Request.

## Tipo y etiquetas

Marca lo que aplique (recuerda asignar la etiqueta correspondiente en GitHub):

- [ ] `feat` · Nueva funcionalidad en Diario, Hábitos, Enfoque, Entreno o Perfil
- [ ] `bug` · Corrección funcional, de persistencia o de diseño
- [ ] `ui/ux` · Jerarquía visual, contraste claro/oscuro o activos
- [ ] `database` · Cambio o índice en SQLite (`DatabaseHelper`)
- [ ] `android` · Gradle, permisos Health Connect o empaquetado APK / AAB
- [ ] `ios` · `Info.plist`, Apple Vision, Apple Salud o Xcode
- [ ] `ia-photo` · Worker `photo-api/`, `GeminiService` o confirmación editable
- [ ] `docs` · `README.md`, `CONTRIBUTING.md`, `docs/` o licencias
- [ ] `test` · Nuevas pruebas o casos de regresión

## Verificación obligatoria

- [ ] `dart format --output=none --set-exit-if-changed lib test` sin cambios pendientes.
- [ ] `dart analyze --fatal-infos` y `flutter analyze --no-pub` sin avisos ni errores.
- [ ] `flutter test --no-pub` aprobado por completo.
- [ ] `node --check photo-api/worker.mjs` y `node --test photo-api/worker.test.mjs` aprobados.
- [ ] Si hay cambios de UI: probado en pantalla estrecha `320 dp` con texto al `145 %` en modo claro y oscuro.
- [ ] Si hubo cambios en SQLite: migración no destructiva conservando aislamiento por `user_id`.
- [ ] Sin claves API, secretos ni archivos temporales incluidos (`git status` y `git diff --check` limpios).

## Evidencia visual o pruebas

Adjunta capturas claro/oscuro o fragmentos relevantes de salida de pruebas si aplica.
