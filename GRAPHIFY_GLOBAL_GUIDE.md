# 🌍 GRAPHIFY GLOBAL - GUÍA UNIVERSAL PARA TODOS SUS PROYECTOS Y AGENTES
## Version: 1.0.0 | Sistema: Windows 10/11 | Alcance: TODOS LOS PROYECTOS
---

## ✅ ESTADO ACTUAL: GRAPHIFY VIENE GLOBALMENTE INSTALADO
Graphify ya no necesita instalación dentro de proyectos. Viene preinstalado en el sistema Windows en:
- Ubicación: C:\Users\USER\AppData\Local\Programs\Graphify...
- Versión: 0.9.115

Verificación rápida (ejecutable desde cualquier directorio):
`powershell
graphify --version
# Output: graphify 0.9.115``nNo necesita pip install, no ocupa espacio en el proyecto, está disponible para TODOS sus proyectos y agentes al instante.

# 📋 PROTOCOLO UNIVERSAL PARA CUALQUIERA DE SUS PROYECTOS

### PASO 1: Verificar que graphify está listo
`powershell
graphify --version
# Debe output: graphify 0.9.115 (inmediato, sin cargar nada pesado)`n`

### PASO 2: Generar grafo inicial (solo primera vez por proyecto)
`powershell
graphify update .`n`

# Verificación rápida:
ls graphify-out/
# Debe mostrar: graph.json + GRAPH_REPORT.md
`

### PASO 3: Protocolo obligatorio de ahorro de tokens
## PROTOCOLO AHORRO EXTREMO DE TOKENS (PARA CUALQUIER PROYECTO)
REGLAS OBLIGATORIAS (siempre en este orden):
1. LEER PRIMERO: graphify-out/GRAPH_REPORT.md (≈5 KB, instantáneo)
   - Contiene: comunidades, nodos principales, estadísticas.
   - Comando: head -20 graphify-out/GRAPH_REPORT.md o cat graphify-out/GRAPH_REPORT.md
2. BÚSQUEDA PUNTUAL: graphify query " termino\ (NUNCA leer graph.json entero)
 - Ejemplos: graphify query \supabase\, graphify query \database\, graphify query \api\
3. NUNCIA hacer:
 - grep -r \funcion\ . para explorar a ciegas (prohibido)
 - Leer graphify-out/graph.json entero (solo usar graphify query)
4. Verificar RAM antes de cualquier operación:
 tasklist //FI \IMAGENAME eq python.exe\ 2>/dev/null | find /I \python\ || echo \✅ 0 MB RAM\
`

### COMANDOS RÁPIDOS PARA CUALQUIER PROYECTO:
| Comando | Para qué sirve |
|---------|-------------|
| graphify --version | Verificar disponibilidad global |
| graphify update . | Generar/actualizar índices locales |
| graphify query \termino\ | Buscar estructura, funciones, llamadas |
| head -20 graphify-out/GRAPH_REPORT.md | Ver mapa general nodos y comunidades |
| tasklist... || echo \0 MB\ | Verificar 0 MB RAM |
| git worktree list | Ver worktrees/ramas asociadas |

# 📁 CONFIGURACIÓN ESTÁNDAR RECOMENDADA PARA TODOS SUS PROYECTOS

### 1. Archivo .graphifyignore (en raíz de cada proyecto)
Contenido obligatorio:


ode_modules/`n.git/`ndist/`nuild/`n.next/
.nuxt/
out/
__pycache__/
.venv/
venv/
env/endor/
target/
coverage/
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

### 2. graphify-out/ en .gitignore (proteger de diffs lentos)
Comando: echo " graphify-out/\ >> .gitignore
`

---

## 🔧 SOLUCIÓN A PROBLEMAS COMUNES

### Problema 1: \graphify no reconocido\
Solución: Ya viene global en Windows. Verificar con graphify --version.

### Problema 2: \El proceso ocupa mucha RAM\
Solución: NUNCA usar graphify update . --viz. Usar solo graphify update .. Verificar RAM con asklist... || echo \0 MB\.

### Problema 3: \¿Cómo sé si hay índices en este proyecto?\
Solución: Verificar si existen graphify-out/graph.json + GRAPH_REPORT.md.

### Problema 4: \Cambié de rama y el grafo ya no sirve\
Solución: git checkout branch + graphify update . (rápido, segundos) + git checkout -.

### Problema 5: \Quiero usarlo en un proyecto nuevo\
Solución: graphify --version → graphify update . → Empezar a usar graphify query \termino\.

# ✅ RESUMEN EJECUTIVO PARA TODOS SUS PROYECTOS

1. INSTALACIÓN GLOBAL: Ya viene en Windows. Verificar: graphify --version.

2. PRIMERA VEZ EN CADA PROYECTO: graphify update . + crear .graphifyignore.

3. SIEMPRE QUE TRABAJE: Paso 1: Leer GRAPH_REPORT.md. Paso 2: graphify query " termino\. Paso 3: Verificar 0 MB RAM.

4. AHORRO DE TOKENS: Hasta 70-90% menos al leer GRAPH_REPORT.md primero, usar graphify query, NUNCA grep a ciegas.

5. CONSUMO DE RAM: 0 MB permanente. Verificarlo al empezar/terminar.

6. COMPATIBILIDAD: Funciona con TODOS sus proyectos y agentes, sin importar lenguaje, tamaño o tipo.

