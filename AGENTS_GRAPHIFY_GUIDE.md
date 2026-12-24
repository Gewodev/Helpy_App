# 📘 GRAPHIFY LOCAL PURO - GUÍA OFICIAL PARA TODOS LOS AGENTES
**Versión:** 1.0.0 | **Actualización:** 2026-12-17 | **Sistema:** Windows 10/11  
**Objetivo:** Indexación estructural 100% en local, 0 MB RAM permanente, máximo ahorro de tokens.  
**Plan:** Gratuito, sin suscripciones, sin dependencia de la nube después de inicializar.

---

## 🛠️ 1. INSTALACIÓN UNA SOLA VEZ (AL ENTRAR A CUALQUIER PROYECTO)

### Paso A: Verificar e instalar Graphify CLI
```bash
# Verificar si ya viene instalado (solo la primera vez)
graphify --version

# Si no imprime versión (o dice "command not found"), instalar silenciosamente:
pip install graphifyy 2>&1 | tail -1
# Alternativa ultra-ligera (si tiene uv):
uv tool install graphifyy 2>&1 | tail -1
```

### Paso B: Crear archivo escudo anti-lag `.graphifyignore`
*(Siempre que el agente empiece en un proyecto nuevo - este archivo NO debe borrarse jamás)*

```text
# Archivo: .graphifyignore (raíz del proyecto)
node_modules/
.git/
dist/
build/
.next/
.nuxt/
out/
__pycache__/
.venv/
venv/
env/
vendor/
target/
coverage/
.cache/
*.min.js
*.min.css
*.map
*.lock
package-lock.json
yarn.lock
pnpm-lock.yaml
*.log
*.sqlite
*.db
```

**Comando para crear (solo si no existe):**
```bash
if [ ! -f .graphifyignore ]; then
  cat > .graphifyignore << 'EOFF'
node_modules/
.git/
dist/
build/
.next/
.nuxt/
out/
__pycache__/
.venv/
venv/
env/
vendor/
target/
coverage/
.cache/
*.min.js
*.min.css
*.map
*.lock
package-lock.json
yarn.lock
pnpm-lock.yaml
*.log
*.sqlite
*.db
EOFF
fi
```

### Paso C: Añadir `graphify-out/` a `.gitignore` (evita que git se lente)
```bash
# Verificar si ya está añadido; si no, agregarlo:
if ! grep -q "graphify-out/" .gitignore; then
  echo "graphify-out/" >> .gitignore
  git add .gitignore && git commit -m "add graphify-out to gitignore" 2>/dev/null || true
fi
```

### Paso D: Generar grafo inicial (solo una vez por proyecto)
```bash
graphify update .
# El proceso escaneará el proyecto, EXCLUYENDO automáticamente todo lo que esté en .graphifyignore.
# Al terminar, creará: graphify-out/graph.json + graphify-out/GRAPH_REPORT.md
```

### Paso E: Verificar que todo quedó perfecto
```bash
# 1. Confirmar archivos generados
ls graphify-out/
# Debería mostrar: graph.json + GRAPH_REPORT.md (más algunos archivos menores)

# 2. Confirmar 0 MB RAM después de indexar
tasklist //FI "IMAGENAME eq python.exe" 2>/dev/null | find /I "python" || echo "✅ 0 MB RAM en memoria"

# 3. Confirmar que .graphifyignore existe
if [ -f .graphifyignore ]; then echo "✅ .graphifyignore activo"; else echo "⚠️ Crear .graphifyignore inmediatamente"; fi

# 4. Confirmar configuración protectora en .gitignore
if grep -q "graphify-out/" .gitignore; then echo "✅ .gitignore protege de diffs lentos"; else echo "⚠️ Añadir graphify-out/ a .gitignore"; fi

# 5. Listo. El proyecto está indexado y listo para usar.
```

---

## 🚀 2. USO DIARIO - QUANDO EL AGENTE TRABAJA EN EL PROYECTO

### Siempre que entre a un proyecto, el agente debe ejecutar ESTOS 3 PASOS ORDENADOS:

#### PASO 1: Verificar si ya hay índices locales (SIEMPRE, NUNCA reindexar si ya existen)
```bash
if [ -d graphify-out ] && [ -f graphify-out/graph.json ] && [ -f graphify-out/GRAPH_REPORT.md ]; then
  echo "✅ ÍNDICES YA LISTOS - SIN REINDEXAR (ahorro de minutos y RAM)"
else
  echo "🔧 ÍNDICES FALTANTES - GENERANDO AHORA..."
  graphify update .
fi
```

#### PASO 2: Verificar consumo de RAM (OBLIGATORIO)
```bash
# Si hay procesos python graphify en memoria, esperar o matarlos
if tasklist //FI "IMAGENAME eq python.exe" 2>/dev/null | find /I "python"; then
  echo "⚠️ Hay procesos graphify en memoria - esperando o matando..."
  pkill -f graphify 2>/dev/null || true
  sleep 2
fi
# Verificar que ya no hay procesos
tasklist //FI "IMAGENAME eq python.exe" 2>/dev/null | find /I "python" || echo "✅ 0 MB RAM - Continuando"
```

#### PASO 3: Aplicar protocolo de ahorro de tokens (SIEMPRE QUE SEA NECESARIO LEER ARQUITECTURA)

**ESTA ES LA PARTE MÁS IMPORTANTE - GUARDAR EN MEMORIA DEL AGENTE:**

```
## PROTOCOLO AHORRO EXTREMO DE TOKENS (4 REGLAS OBLIGATORIAS)

1. NUNCA usar grep/find para "explorar a ciegas" la arquitectura de un proyecto.
   - Queda prohibido ejecutar: `grep -r "funcion" .` o `find . -name "*.ts"` solo para entender la estructura.

2. LEER PRIMERO: `graphify-out/GRAPH_REPORT.md` (~5 KB, instantáneo, da mapa general).
   - Contiene: comunidades, nodos principales ("God Nodes"), estadísticas rápidas.
   - Comando: `head -20 graphify-out/GRAPH_REPORT.md` o simplemente `cat graphify-out/GRAPH_REPORT.md`

3. BÚSQUEDA PUNTUAL: `graphify query "termino"` (devuelve solo lo necesario, NUNCA todo el grafo).
   - Ejemplos reales:
     * `graphify query "supabase"` → muestra nodos y conexiones a Supabase
     * `graphify query "database"` → muestra referencias a bases de datos
     * `graphify query "api"` → muestra endpoints y llamadas a API
     * `graphify query "estimate"` → encuentra la función estimate y quién la llama
   - **Nunca** leer `graphify-out/graph.json` entero. El JSON es para consultas quirúrgicas, no para lectura completa.

4. LECTURA MÍNIMA DE ARCHIVOS ORIGINALES:
   - Una vez ubicado el archivo/función exacto en el grafo (Paso 3), leer SOLO esas líneas o función.
   - **Prohibido:** Leer archivos completos para "entender el proyecto".
   - **Regla de oro:** Si graphify query no devuelve el resultado esperado, preguntar en lugar de hacer grep ciego.

### COMANDOS RÁPIDOS PARA MEMORIZAR (SIEMPRE EN ESTE ORDEN):

| Comando | Para qué sirve |
|---------|----------------|
| `graphify --version` | Verificar/installar CLI (primera vez solo). |
| `graphify update .` | Generar/actualizar índices LOCALMENTE (gracias a .graphifyignore, es rápido, segundos). |
| `graphify query "termino"` | Buscar estructura, funciones, llamadas, dependencias (siempre, nunca leer graph.json entero). |
| `head -20 graphify-out/GRAPH_REPORT.md` | Ver mapa general de comunidades y nodos principales (5 KB, instantáneo). |
| `tasklist //FI "IMAGENAME eq python.exe" 2>/dev/null | find /I "python" || echo "0 MB"` | Verificar consumo de RAM (obligatorio al empezar y terminar). |
| `git worktree list` | Ver worktrees asociados al repositorio (si hay ramas paralelas). |
| `echo "graphify-out/" >> .gitignore` | Una sola vez por proyecto, evitar lentitudes de git. |

---

## 🌿 3. WORKTREES Y RAMAS - SIN LIOS

### Detectar si hay worktrees asociados:
```bash
git worktree list
```
*Si hay más de una ruta, el grafo actual corresponde al worktree en uso.*

### Cambiar a otra rama/worktree y actualizar grafo (rápido, segundos):
```bash
# 1. Moverse a la otra branch
git checkout nombre-branch

# 2. Actualizar grafo (gracias a .graphifyignore, NO reescanea dependencias pesadas):
graphify update .

# 3. Hacer consultas...
graphify query "alguna_funcion"

# 4. Regresar al worktree original
git checkout -
```

### Si hay cambios en main respecto al worktree:
```bash
# Volver al main, actualizar grafo (solo lo que cambió, instantáneo):
git checkout main
graphify update .

# Regresar a la branch en trabajo
git checkout -
```

**Regla de oro:** NUNCA `graphify update .` sin haber verificado el Paso 2 (RAM cero). Si necesita visualización en navegador, usar `graphify update . --viz` solo ese momento y cerrar.

---

## 📊 4. VERIFICACIÓN FINAL - CADA VEZ QUE EL AGENTE TERMIEN UNA TAREA

```bash
# 1. Confirmar que los índices siguen intactos
ls graphify-out/
# Debe existir: graph.json + GRAPH_REPORT.md

# 2. Confirmar 0 MB RAM
tasklist //FI "IMAGENAME eq python.exe" 2>/dev/null | find /I "python" || echo "✅ 0 MB RAM después de terminar"

# 3. Confirmar que los archivos protectores siguen ahí
if [ -f .graphifyignore ]; then echo "✅ .graphifyignore activo"; else echo "⚠️ .graphifyignore extraviado"; fi
if grep -q "graphify-out/" .gitignore; then echo "✅ .gitignore protege"; else echo "⚠️ .gitignore desprotegido"; fi

# 4. Listo. El agente puede cerrar o empezar otro proyecto.
```

---

## 📦 5. RESUMEN EJECUTIVO (LO QUE TODO AGENTE DEBE SABER DE MEMORIA)

```
📌 GRAPHIFY LOCAL - PROTOCOLO COMPLETO (GUARDAR ESTO)

1. INSTALACIÓN UNA VEZ: graphify --version (si falla, pip install graphifyy).
   Luego: graphify update . (genera graph.json + GRAPH_REPORT.md en segundos).

2. ARCHIVOS OBLIGATORIOS (crearlos al empezar si no existen):
   - .graphifyignore (excluye dependencias, caches, builds pesados).
   - graphify-out/ en .gitignore (evita diffs lentos de git).

3. AL ENTRAR A PROYECTO:
   - Si ya existen graphify-out/graph.json + GRAPH_REPORT.md → SIN REINDEXAR.
   - Si no existen → graphify update . (único comando necesario).
   - Verificar RAM: tasklist... || echo "0 MB".
   - Aplicar protocolo ahorro tokens:
     * Paso 1: Leer GRAPH_REPORT.md primero (mapa general).
     * Paso 2: Usar graphify query "termino" (búsquedas puntuales).
     * Paso 3: NUNCA grep a ciegas, NUNCA leer graph.json entero.
     * Paso 4: Leer solo las funciones/rangos de líneas necesarios.

4. USO DIARIO:
   - Consultas: graphify query "termino" (siempre).
   - Ver mapa: head -20 graphify-out/GRAPH_REPORT.md.
   - Sin conexión a internet/cloud necesaria después de la inicialización.

5. WORKTREES Y RAMAS:
   - Detectar con git worktree list.
   - Cambiar de branch: git checkout branch + graphify update . (rápido).
   - Regresar: git checkout -.
   - Nunca graphify update sin confirmar que hay 0 MB RAM.

6. AL TERMINAR:
   - Confirmar: ls graphify-out/ (deben existir los 2 archivos principales).
   - Confirmar 0 MB RAM.
   - Confirmar configuración protectora (.graphifyignore + .gitignore).
   - Listo. Listo para otro proyecto o cierre.

✅ CON ESTO: Graphify 100% local, gratis, 0 MB RAM permanente, sin depender de la nube,
sin errores de indexación, y listo para cualquier proyecto o worktree al instante.
```

**FIN DE LA GUÍA OFICIAL**. Todo agente que entre a cualquier proyecto debe leer este archivo (o tenerlo en su contexto de memoria) antes de ejecutar cualquier comando. Seguirlo ciegamente garantiza:
- ✅ 0 MB RAM permanente
- ✅ Máximo ahorro de tokens (hasta 70-90% menos por consulta)
- ✅ Sin dependencia de la nube después de inicializar
- ✅ Sin lentitudes por indexación basura
- ✅ Funcionamiento en cualquier proyecto, cualquier rama, cualquier worktree