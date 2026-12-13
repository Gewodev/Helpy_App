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

Desde la raíz, crea una rama a partir de `dev`.

~~~sh
git fetch origin
git switch dev
git pull --ff-only
git switch -c fix/escaneo-codigo
~~~

1. Haz commits con un alcance claro. Describe qué cambió en mensajes como `fix: validar códigos de barras antes de consultar el catálogo`.
2. Ejecuta `dart analyze` y `flutter test` desde `HelpyFlutter`. Si el cambio afecta Android, comprueba también que `flutter build apk --debug` termina y prueba el flujo en un dispositivo o emulador.
3. Sube la rama con `git push -u origin fix/escaneo-codigo` y abre una pull request hacia `dev`. Vincula la incidencia si existe, explica cómo verificaste el cambio y agrega capturas cuando cambie la interfaz.
4. Abre una pull request de `dev` a `main` para integrar un conjunto de cambios verificado. Conserva el historial compartido al integrar estas dos ramas.

Un reporte de error debe indicar versión, dispositivo o emulador, pasos para reproducirlo, resultado esperado y resultado observado. En incidencias de diseño, añade dimensiones de pantalla y escala de texto cuando sean relevantes. [Abrir una incidencia](https://github.com/Gewodev/Helpy_App/issues/new)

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
