# Fuentes del catálogo nutricional

El catálogo sin conexión vive en `HelpyFlutter/assets/nutrition_catalog.json`. Cada fila tiene un ID estable, un nombre en español, alias de búsqueda y cuatro valores nutricionales. Las referencias por 100 g usan la porción comestible en el estado indicado en el nombre. Las preparaciones con `serving` igual a `porción` usan el rendimiento publicado por la fuente.

- USDA FoodData Central, SR Legacy, abril de 2018. Los registros seleccionados se identifican con el enlace de FoodData Central en `sourceUrl`. Los datos están en el dominio público bajo CC0. [Descargas](https://fdc.nal.usda.gov/download-datasets/) · [Licencia](https://fdc.nal.usda.gov/api-guide/#licensing)
- Aguaymanto, sanky, cocona, pitahaya amarilla y camu camu. Las referencias se tomaron de las medias publicadas en la tabla 2 de Obregón-La Rosa et al. (2021). [Revista de Investigaciones Altoandinas](https://doi.org/10.18271/ria.2021.202)
- Harinas andinas. Las referencias de la tabla 1 de *Characterization and Technological Potential of Underutilized Ancestral Andean Crop Flours from Ecuador* corresponden a muestras ecuatorianas. La publicación usa CC BY 4.0. [Agronomy](https://doi.org/10.3390/agronomy11091693) · [Licencia](https://creativecommons.org/licenses/by/4.0/)
- La cañihua Ramis y la maca en polvo se referencian a muestras analizadas por equipos peruanos en las tablas 1 y 6 de sus respectivos estudios. [Moscoso-Mujica et al.](https://doi.org/10.4067/S0717-75182017000200005) · [Guevara et al.](https://www.scielo.org.pe/scielo.php?pid=S2077-99172016000100006&script=sci_arttext)
- La conserva de anchoveta en aceite usa la ficha nutricional del fabricante peruano Conservas Dorita. [Productos y fichas](https://conservasdorita.pe/productos/)
- Recetas Nestlé Perú. Los valores por porción corresponden a la versión específica que enlaza cada fila. Por ejemplo, la chocolatada tiene una referencia con leche evaporada y otra con merengue. [Chocolate caliente con leche evaporada](https://www.recetasnestle.com.pe/recetas/chocolate-caliente) · [Chocolatada caliente con merengue](https://www.recetasnestle.com.pe/recetas/chocolatada-caliente-ideal)
- El INS mantiene las Tablas Peruanas de Composición de Alimentos. La ficha de la 11.ª edición indica CC BY-NC-ND 3.0 US. El INS publica las tablas completas para consulta en línea. [Ficha y derechos](https://repositorio.ins.gob.pe/items/945f2705-5700-4561-9281-974adb816604/full) · [Tablas peruanas](https://tablasperuanas.ins.gob.pe/)
- Los productos envasados se consultan en Open Food Facts con las búsquedas y el lector de códigos de barras. Su base se distribuye bajo ODbL. [Licencia](https://openfoodfacts.github.io/documentation/docs/Product-Opener/api/tutorials/license-be-on-the-legal-side/)

Las filas heredadas sin una referencia individual aparecen como «Catálogo local». Las preparaciones ajustables del estimador suman los aportes de sus ingredientes y se identifican como estimaciones en la app.

## Actualizar el catálogo

1. Conserva los IDs existentes y revisa el estado del alimento (crudo, cocido o en conserva) antes de incorporar valores. Incluye la fuente individual y añade alias de uso común cuando corresponda.
2. Para una referencia USDA, registra el enlace con formato `https://fdc.nal.usda.gov/food-details/<fdc_id>/nutrients`, el nombre de la fuente `USDA FoodData Central` y los alias en español. Descarga el archivo CSV comprimido desde FoodData Central y ejecuta el comando desde la raíz del repositorio.

   ```powershell
   python HelpyFlutter/tool/update_usda_catalog.py ruta/al/FoodData_Central_sr_legacy_food_csv_2018-04.zip
   ```

3. Revisa los cambios y ejecuta `flutter test test/peruvian_catalog_test.dart` desde `HelpyFlutter`.
