# Ultra-Reporte de Arquitectura y Diseño · Helpy Super-App

Este documento consolida la ingeniería inversa arquitectónica, los motores matemáticos de fisiología y nutrición, los repositorios abiertos compatibles por licencia y el estado real verificado de **Helpy** (`SQLite v9`, autenticación local, captura fotográfica IA y sincronización de relojes inteligentes).

---

## 1. Síntesis comparativa: Cal AI · Fitia · Symmetry · Helpy

| Eje de producto | Cal AI | Fitia | Symmetry | Implementación en Helpy |
| --- | --- | --- | --- | --- |
| **Estética dominante** | Soft-Bento diurno claro + aro calórico hero y 3 tarjetas de macros (`Prot`, `Carb`, `Grasa`) | Buscador instantáneo unificado + desglose claro de ingredientes y porciones caseras | Alto contraste anatómico con mapa anterior/posterior y carga por grupo | Sistema adaptativo Light (`#F6F7F9`) y Dark (`#0B0F17`), sin degradados, tipografía tabular |
| **Captura nutricional** | Foto -> esquema JSON estructurado -> aro calórico + slider de porción | Búsqueda sub-65 ms + platos compuestos + cascada de código de barras | No cierra el ciclo con nutrición | Cascada de código de barras (`SQLite` -> `world` -> `pe` -> `es` -> OCR/galería) + 135 bases + 77 platos compuestos RAG offline + desglose vivo por ingrediente (`±5 g`/`±15 g`) |
| **IA fotográfica** | VLM con salidas JSON estrictas + cálculo determinista externo | IA visual + verificación contra tablas locales | Escaneo corporal para rangos | Cloudflare Worker [`photo-api/worker.mjs`](../photo-api/worker.mjs) desplegado (`https://helpy-photo.maxcerronbarrial.workers.dev`) con **gemini-3.1-flash-lite**, esquema acotado a 135 alimentos locales y confirmación editable |
| **Entrenamiento** | No aplica | Básico | Mapa muscular interactivo con calor semanal y sobrecarga | 100 ejercicios offline (29 anatomía limpia monocolor Light/Dark + 71 monocromo adaptativo CC BY-SA 4.0, 387 WebPs), variantes biomecánicas de agarre/ángulo, intensidad 7 d, rutinas 3 fases con modo `Por tiempo`, `3-2-1`, barra flotante y resumen editable |
| **Privacidad y cuentas** | Nube + suscripción | Backend Go/PostgreSQL en nube | Nube | **Offline-first total en SQLite v9** aislado por `user_id` sin suscripciones ni fuga de datos |

---

## 2. Repositorios abiertos analizados y política de licencias

> [!IMPORTANT]
> Solo se integran activos y código con licencias permisivas (**MIT**, **CC0 / The Unlicense**, **CC BY-SA 4.0** conservando atribuciones). Los proyectos **GPLv3** y **AGPL-3.0** se estudian únicamente como referencia arquitectónica sin copiar código fuente dentro del cliente binario.

| Repositorio | Licencia | Qué aporta al ecosistema | Estado en Helpy |
| --- | --- | --- | --- |
| [`yuhonas/free-exercise-db`](https://github.com/yuhonas/free-exercise-db) | Unlicense (CC0) | Identificadores estandarizados, equipamiento y secuencia de ejecución | Integrado y ampliado a 100 ejercicios con variantes biomecánicas |
| [`HichamELBSI/react-native-body-highlighter`](https://github.com/HichamELBSI/react-native-body-highlighter) | MIT | Rutas SVG anteriores y posteriores por músculo sin distorsión | Integrado en `HelpyFlutter/assets/anatomy/` |
| [`bryllim/workout-guide`](https://github.com/bryllim/workout-guide) & [`everkinetic/data`](https://github.com/everkinetic/data) | MIT / CC BY-SA 4.0 | Poses anatómicas base adaptadas al contraste claro/oscuro | Activo con atribución en `assets/exercises/LICENSE.txt` |
| [`USDA FoodData Central`](https://fdc.nal.usda.gov/) & TPCA CENAN Perú | Dominio público / Pública INS | Densidades por 100 g para alimentos frescos y platos criollos | Seed verificada de **135 alimentos base** en `assets/nutrition_catalog.json` |
| [`Open Food Facts`](https://world.openfoodfacts.org/terms-of-use) | ODbL 1.0 | Fichas globales (`world`) y regionales (`pe`, `es`) por EAN-13/UPC/Code 128 | Consulta remota en confirmación y códigos de barras con caché 30 d |
| [`google-research-datasets/Nutrition5k`](https://github.com/google-research-datasets/Nutrition5k) | Research / CC | Patrón de escala por plato/cubierto y separación RGB -> masa -> macros | Referencia de ingeniería aplicada al prompt de `photo-api/` |
| [`mr-anvesh/Cal-ai`](https://github.com/mr-anvesh/Cal-ai) | Open Source | Flujo UX: foto -> anillo calórico -> slider táctil fluido -> guardado | Referencia visual y UX incorporada en `FoodEditor` |
| [`openfoodfacts/robotoff`](https://github.com/openfoodfacts/robotoff), [`wger`](https://github.com/wger-project/wger), [`OpenNutriTracker`](https://github.com/simonoppowa/OpenNutriTracker) | AGPL-3.0 / GPLv3 | Patrones de moderación OCR, sobrecarga progresiva y Clean Architecture | **Solo estudio arquitectónico** (cero copia de código) |

---

## 3. Pipeline nutricional: búsqueda instantánea, platos peruanos y cascada de barras

### 3.1 Catálogo local TPCA + USDA + RAG compuesto (`FoodRagEngine`)
- [`assets/nutrition_catalog.json`](../HelpyFlutter/assets/nutrition_catalog.json) reúne **135 ingredientes verificados** (incluyendo *ají amarillo*, *rocoto*, *culantro*, *olluco*, *cancha serrana*, *papa amarilla*, *frejol canario*, *pan francés*, *leche evaporada*, *pollo a la brasa*, *chicharrón*, *corazón de res*, *lúcuma*, *maracuyá*, *tamal*, *chicha morada* y cortes/insumos andinos, amazónicos, marinos y chifa).
- [`FoodRagEngine`](../HelpyFlutter/lib/services/food_rag_engine.dart) calcula totales exactos a partir de **77 platos compuestos** (entre ellos *Ají de gallina*, *Lomo saltado*, *Ceviche con camote, choclo y cancha*, *Arroz con pollo*, *Seco con frejoles*, *Causa limeña*, *Arroz chaufa*, *Tallarines verdes*, *Pollo a la brasa*, *Papa a la huancaína*, *Carapulcra*, *Olluquito*, *Tacu tacu*, *Caldo de gallina*, *Anticuchos* y *Pan con chicharrón*), desglosando cada `FoodIngredient` con macros individuales, distintivo *Condimento*, exclusión/ajuste en `±5 g`/`±15 g` y selector de *Momento del día* junto a *Agregar comida* en [`FoodEditor`](../HelpyFlutter/lib/screens/food_editor.dart).
- **Lista única en [`SearchScreen`](../HelpyFlutter/lib/screens/search_screen.dart):** combina recientes del usuario, platos compuestos RAG, catálogo base local y consulta explícita remota (al confirmar o pulsar buscar, nunca en cada pulsación de tecla), sin exponer nombres de proveedores externos en la interfaz.

### 3.2 Cascada de detección de códigos de barras (4 niveles)
Implementada en [`FoodSearchService.byBarcode`](../HelpyFlutter/lib/services/food_search_service.dart) y [`ScanScreen`](../HelpyFlutter/lib/screens/scan_screen.dart):
1. **Nivel 1 · SQLite local (`barcode_cache`):** lectura instantánea offline (caché acotada a 30 días o 250 fichas por usuario/dispositivo).
2. **Nivel 2 · Consulta global (`world.openfoodfacts.org`):** normalización automática EAN-8 / UPC-E / UPC-A (12 dígitos con o sin `0` inicial) / EAN-13 / Code 128 (`extractBarcodeFromScan`) y normalización comercial (`cleanProductBrand` + `normalizeFoodDisplayName`).
3. **Nivel 3 · Fallback regional Perú y español (`pe.openfoodfacts.org` -> `es.openfoodfacts.org`):** consulta secuencial si el índice previo responde `404` o carece de nutriments válidos.
4. **Nivel 4 · Rescate OCR en dispositivo (`LabelReader`):** ante un código no indexado en tienda local, la tarjeta de resultado ofrece el botón directo **Fotografiar tabla nutricional (OCR)** vía Google ML Kit / Apple Vision.

### 3.3 Pipeline de foto a calorías en 5 etapas (`photo-api/` + `GeminiService`)
1. **Captura segura en móvil (`ScanScreen`):** redimensión en cliente (`<= 960 px`, JPEG/PNG `< 1,5 MB`, metadatos EXIF descartados) y consentimiento explícito que muestra el host exacto (`configuredHost`).
2. **Descomposición visual (`photo-api/worker.mjs`):** Gemini Flash-Lite (`MINIMAL thinking`) devuelve JSON estricto restringido mediante `responseJsonSchema` a `identified`, `name`, e `ingredients[]` con IDs enumerados de `nutrition_catalog.json` y nivel de `confidence`.
3. **Aritmética determinista en el teléfono (`calculatePhotoNutrition`):** la IA jamás calcula calorías; [`GeminiService`](../HelpyFlutter/lib/services/gemini_service.dart) multiplica `(grams / 100) * nutrientes_verificados` y marca en ámbar `(por confirmar)` los componentes con `confidence < 0.75`.
4. **Confirmación humana (`FoodEditor`):** aro energético hero, mini anillos de proteínas/carbos/grasas, slider `25 g–800 g` (o `0,5×–4×`), desglose **`Ingredientes de la porción`** personalizable por componente y edición manual completa junto al selector de momento del día.
5. **Seguridad y cuota:** `GEMINI_API_KEY` reside únicamente como secreto en Cloudflare Worker protegido por `DurableObject` (`DailyBudget`) y `CLIENT_RATE`. Sin `-dart-define=HELPY_PHOTO_API=...`, la app mantiene fotografía privada local con miniatura SQLite y OCR sin red.

---

## 4. Motores matemáticos de fisiología y entrenamiento

Todos los cálculos viven como funciones puras en [`UserProfile`](../HelpyFlutter/lib/models/user_profile.dart) y [`training_set.dart`](../HelpyFlutter/lib/models/training_set.dart):

- **Tasa Metabólica Basal (Mifflin-St Jeor):**
  $$\text{TMB} = (10 \cdot \text{peso}_{\text{kg}}) + (6.25 \cdot \text{altura}_{\text{cm}}) - (5 \cdot \text{edad}) + s \quad (s = +5\text{ H},\ -161\text{ M})$$
- **Objetivo calórico y proteínas:** además de *Bajar Grasa*, *Mantener Peso* y *Aumentar Masa Muscular*, Helpy soporta **`Recomposición Corporal`** (`-150 kcal/día`, objetivo proteico `2.0 g/kg` con tope saludable del `38 %` del aporte calórico diario).
- **Calorías quemadas unificadas (`AppProvider.burnedCaloriesForDay`):**
  $$\text{Quemadas}_{\text{día}} = \max\Big(\text{Calorías activas del reloj},\ \text{Kcal entrenamiento (MET)} + \text{pasos} \times 0.04 \times \tfrac{\text{peso}}{70}\Big)$$
  La meta efectiva del día suma este gasto al objetivo nutricional para mantener coherentes *Comidas*, *Pasos/Reloj* y *Entreno*.
- **1RM estimado (Epley para `1–12` repeticiones):** `load * (1 + reps / 30)`.
- **Intensidad semanal anatómica y fatiga (`allWeeklyIntensities`, `muscleLoad`):** suma series efectivas en ventana móvil de 7 días (`músculo principal = 1.0`, `secundario = 0.5`) normalizadas antropométricamente con curva exponencial de recuperación `exp(-carga / tau)` en escalas claras (`Sin estímulo`, `Baja`, `Moderada`, `Alta`, `Máxima`), eliminando rangos tipo videojuego.

---

## 5. UI/UX, hábitos, enfoque y relojes inteligentes

- **Diario nutricional:** encabezado minimalista con selector de fecha, racha y calendario, tarjeta hero calórica con gasto diario unificado, listado cronológico único bajo **Comidas de hoy** (etiqueta de momento de comida por fila, sin cajas separadas vacías) y tarjetas bento de **Hidratación** y **Pasos / Calorías quemadas**.
- **Hábitos y Enfoque:** creación de hábitos sin etiquetas *chip* desordenadas (selector circular de icono, color, meta semanal `- / +` y conmutador estructurado de recordatorio diario). **Concentración** combina título anclado poco intrusivo, temporizador Pomodoro limpio con pantalla completa horizontal sin lag (único canal reactivo `ValueNotifier` sincronizado por reloj del sistema) y **Bloc de notas** persistido localmente en `app_settings`.
- **Entreno y sesión guiada:** mapas musculares anterior/posterior ampliados (`228 px`) en tarjeta limpia, creador dinámico de rutinas en 3 fases (**Calentamiento · Principal · Estiramiento** con programación semanal opcional), selector de inicio rápido o sesión programada para hoy, cuenta regresiva **`3 · 2 · 1`**, vista central limpia con ilustración anatómica vectorizada sin bordes y **Resumen de la rutina** editable antes del guardado atómico.
- **Relojes inteligentes (Android Health Connect & iOS Apple Salud):** [`AndroidManifest.xml`](../HelpyFlutter/android/app/src/main/AndroidManifest.xml) declara `READ_STEPS` y `READ_ACTIVE_CALORIES_BURNED`; cualquier reloj que sincronice con Health Connect (Huawei Health, Samsung Health, Wear OS, Garmin, Xiaomi) o Apple Health en iOS alimenta automáticamente pasos y calorías activas.

---

## 6. Estado real verificado: base de datos, autenticación, IA y conectores

| Subsistema | Implementación real verificada | Estado actual |
| --- | --- | --- |
| **Base de datos SQLite (`DatabaseHelper` v9)** | 14 tablas (`users`, `sessions`, `profiles`, `weight_logs`, `height_logs`, `food_logs`, `water_logs`, `training_sets`, `barcode_cache`, `habits`, `habit_logs`, `focus_sessions`, `workout_routines`, `app_settings`), `WAL` + `busy_timeout = 5000` + `quick_check`, aislamiento estricto por `user_id`. | **100 % operativo local** |
| **Autenticación (`AuthProvider`)** | Hash `v2$` salado + PBKDF2 HMAC-SHA256 de 10 000 iteraciones ejecutado en `Isolate.run`, tokens de sesión en `sessions` con expiración y cierre limpio de caches al cambiar de usuario. Google OAuth es opcional mediante `HELPY_GOOGLE_CLIENT_ID`. | **100 % operativo local** |
| **Foto IA (`photo-api/` + `GeminiService`)** | Worker desplegado en `https://helpy-photo.maxcerronbarrial.workers.dev` (`GET /health` -> `ok: true`, `model: gemini-3.1-flash-lite`, `catalogSize: 135`, `configured: false`). Solo falta cargar `GEMINI_API_KEY` vía `pnpm dlx wrangler@4.173.1 secret put GEMINI_API_KEY --config photo-api/wrangler.toml`. | **Desplegado y conectado · pendiente solo secreto `GEMINI_API_KEY`** |
| **Conectores externos** | Open Food Facts (`world` -> `pe` -> `es`) operativo vía HTTPS con normalización de marcas/cantidades, decodificación de cámara/galería y rate limit; Health Connect / Apple Salud implementado con degradación segura ante permisos denegados. | **Integrado y probado** |
| **Arte anatómico de ejercicios** | **100 ejercicios offline (387 WebPs totales):** 29 ejercicios con arte anatómico limpio de un solo color en Light (`#E11D48`) y Dark (`#FF375F`), más 71 ejercicios con contorno técnico monocromo adaptativo CC BY-SA 4.0. | **100/100 ejercicios listos sin artefactos** |
