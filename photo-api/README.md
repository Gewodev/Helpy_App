# Estimación por foto

El servicio opcional recibe JPEG o PNG de hasta 1,5 MB en `POST /estimate`. Gemini 3.1 Flash-Lite identifica ingredientes del catálogo y propone sus cantidades en gramos. Flutter calcula los valores nutricionales y muestra la revisión antes de guardar.

Se puede empaquetar el Worker desde la raíz sin publicarlo.

~~~sh
pnpm dlx wrangler@4.173.1 deploy --config photo-api/wrangler.toml --dry-run
~~~

Para usarlo, configura `GEMINI_API_KEY` como secreto del Worker y mantén el proyecto de Gemini sujeto a la cuota que elijas. Define `HELPY_PHOTO_API` al compilar la app con la URL HTTPS de la ruta `/estimate`.

El Worker aplica dos solicitudes por minuto por IP y doce solicitudes globales por día UTC de forma predeterminada. Las llamadas al proveedor consumen cupo aunque el resultado sea insuficiente. El presupuesto evita llamadas adicionales cuando se agota. El Worker procesa las imágenes en memoria y no almacena copias ni registros de comida. El proveedor recibe la imagen reducida.

Antes de habilitar un despliegue público, integra autenticación del cliente en el borde para que terceros no puedan agotar la cuota de la app. [Cloudflare Workers Rate Limiting](https://developers.cloudflare.com/workers/runtime-apis/bindings/rate-limit/) · [Gemini precios y uso de datos](https://ai.google.dev/gemini-api/docs/pricing)
