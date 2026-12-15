# Worker de estimación por foto

El Worker recibe JPEG o PNG de hasta 1,5 MB en `POST /estimate`. Gemini 3.5 Flash-Lite propone ingredientes y cantidades en gramos. El cliente convierte cantidades en calorías y nutrientes usando los valores por 100 g del catálogo.

```sh
node --test photo-api/worker.test.mjs
pnpm dlx wrangler@4.173.1 deploy --config photo-api/wrangler.toml --dry-run
```

La configuración admite hasta 100 intentos al día UTC y dos solicitudes por minuto por IP. Cada llamada al proveedor consume un intento, aun si la foto es difícil de identificar. La cuota efectiva de Gemini depende del proyecto y del modelo. [Límites de Gemini](https://ai.google.dev/gemini-api/docs/rate-limits)

Esta integración está destinada a pruebas internas permitidas. Configura `GEMINI_API_KEY` y `INTERNAL_PHOTO_TOKEN` como secretos del Worker. Usa un token aleatorio de al menos 32 caracteres y autentica las llamadas internas con `Authorization: Bearer …`. Guarda ambos secretos fuera del cliente móvil, del repositorio y de los logs. `GET /health` informa del modelo, tamaño del catálogo y presencia de la configuración.

La versión de Helpy que incluye menores utiliza cámara local para adjuntar fotos, buscar un plato y corregir su porción. El escaneo de códigos y la lectura de etiquetas siguen disponibles en el dispositivo. Google restringe Gemini API en aplicaciones dirigidas a menores de 18 años o que probablemente utilicen. [Términos de Gemini API](https://ai.google.dev/gemini-api/terms#age-requirements)
