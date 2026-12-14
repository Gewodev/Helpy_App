# Contribuir a Helpy

El entorno de desarrollo y los comandos para ejecutar la app están en el [README](README.md).

## Ramas

| Rama | Uso |
| --- | --- |
| `main` | Rama principal. Contiene cambios revisados y verificados que pueden entrar en una versión. |
| `dev` | Integración y pruebas antes de actualizar `main`. |
| `feat/<tema>` | Una funcionalidad nueva, por ejemplo `feat/busqueda-alimentos`. |
| `fix/<tema>` | Una corrección, por ejemplo `fix/escaneo-codigo`. |
| `docs/<tema>` | Documentación, por ejemplo `docs/instalacion-android`. |
| `hotfix/<tema>` | Corrección urgente que parte de `main` y se integra también en `dev`. |

Usa nombres en minúsculas con guiones y evita crear varias ramas para el mismo cambio.

## Preparar un cambio

Desde la raíz, crea una rama desde la versión remota de `dev`.

~~~sh
git fetch origin
git switch -c fix/escaneo-codigo origin/dev
~~~

1. Haz commits con un alcance claro. Describe qué cambió en mensajes como `fix: validar códigos de barras antes de consultar el catálogo`.
2. Ejecuta el formato, el análisis y las pruebas del [README](README.md#verificación-antes-de-una-pull-request). Si el cambio afecta Android, prueba también el flujo en un dispositivo o emulador.
3. Sube la rama con `git push -u origin fix/escaneo-codigo` y abre una pull request hacia `dev`. Vincula la incidencia y explica cómo verificaste el cambio.
4. Abre una pull request de `dev` a `main` para integrar un conjunto de cambios verificado. Conserva el historial compartido al integrar estas dos ramas.

## Evidencia que ayuda a revisar

| Cambio | Evidencia |
| --- | --- |
| Diseño o navegación | Capturas de los estados que cambian y verificación en una pantalla pequeña, con la escala de texto indicada. |
| Persistencia | Versión de SQLite de origen y de destino, con una prueba de migración que conserve datos existentes. |
| Cámara, catálogo o IA | Caso de éxito, cancelación y comportamiento sin permiso, sin red o sin servicio configurado. Usa datos de prueba. |
| Android | Modelo o emulador, versión de Android y resultado de instalación o actualización. |

Para reportar un fallo, incluye la versión, los pasos para reproducirlo y los resultados esperado y observado. Usa capturas y registros sin datos personales ni credenciales. [Abrir una incidencia](https://github.com/Gewodev/Helpy_App/issues/new)

## Etiquetas de GitHub

Elige una etiqueta de tipo, como `bug`, `enhancement` o `documentation`, y la etiqueta de área del flujo afectado. Las áreas disponibles incluyen nutrición, diseño, escáner, entrenamiento, actividad, datos, integraciones, Android e iOS. Usa `accessibility` si el problema impide operar la interfaz con una tecnología de asistencia.

- **Alta.** Bloquea un flujo principal, compromete datos o impide publicar una versión.
- **Media.** Afecta un flujo frecuente, con una alternativa disponible.
- **Baja.** Ajuste visual o de documentación que permite seguir usando el flujo.

Usa `good first issue` para tareas acotadas con un resultado verificable. [Ver etiquetas](https://github.com/Gewodev/Helpy_App/labels)

## Versiones

La versión se define en `HelpyFlutter/pubspec.yaml`, por ejemplo `1.2.0+7`. En el ejemplo, `1.2.0` es la versión visible y `7` es el número de compilación. Usa mayor, menor o parche según el alcance del cambio e incrementa el número de compilación en cada distribución. [Versionado semántico](https://semver.org/lang/es/)

1. Incluye el cambio de versión y las notas de cambios relevantes en la revisión hacia `main`.
2. Comprueba que el commit de `main` corresponde a la compilación verificada.
3. Etiqueta ese commit con una etiqueta anotada como `v1.2.0`. En GitHub, las etiquetas de versión identifican commits y las etiquetas de colores identifican incidencias y pull requests.

~~~sh
git switch main
git pull --ff-only
git tag -a v1.2.0 -m "Helpy 1.2.0"
git push origin v1.2.0
~~~
