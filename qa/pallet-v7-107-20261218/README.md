# Scrapyard · Palé V7, captura nativa de comparación (solo QA)

**Preparado, no ejecutado ni publicado.** La candidatura de producto `1190b6a32c76594d6df80586898af8aec0d12e77` se reconstruye desde Test #107 `54ad1a72c18d08035503b83a520311cbbc8084ad` (árbol `dfc451c4deb82b1cd57e346ced9063ba157e9afc`). El commit de transporte solo añadiría este kit y un workflow nuevo. Nunca mezclar el transporte, no reusar su rama y no ejecutar nada hasta que autorice el coordinador. La validación funcional independiente del producto no sustituye el juicio de las imágenes.

## Seis PNG, sin zoom artificial

- `h-A-old` y `h-B-old`: mismo encuadre normal junto al casco oriental; el viejo palé se ve solo en A. El casco fijo no se movió.
- `h-B-intact` y `h-B-open`: misma posición del robot, cámara, fov y luz junto a Aparejos. Entre los dos, un toque real de maza N1 y 38 fotogramas para el impacto. Queda el paso libre.
- `v-B-intact` y `v-B-open`: el mismo caso al ancho móvil. En horizontal y vertical se lee la boca del paso, no se presume que esos marcos enseñen los 24,16 m del rodeo. La prueba funcional de ida/vuelta V7 da 24,16 m a pie intacto, 5,72/5,80 m abierto. No cambia la ruta exterior; no se necesita maza para el rodeo.

Se carga la escena real completa con cámara y HUD habituales, mismo día 6 y semilla 61374. Captura en framebuffer nativo X11 después de draw. Sin recorte, retoque, montaje ni GIF. Pose vieja (-20,-38.68) y nueva (-25.68,-46.17) en terreno. El casco antiguo se compara en H para no gastar otra toma en repetir el mismo hecho; el cambio activo sí se ve en H y V. Se exige igualdad de las capturas emparejadas en cámara, luz, posición y huella de mundo; se repinta solo el estado legal que modifica la maza. El recibo no mide calidad estética ni vídeo continuo.

## Transporte hipotético, solo con aprobación posterior

Alta inicial única (el ref no debe existir ni haberse usado), padre directo exacto en Test, no force ni reintentos; verificar Test antes de considerar un lanzamiento. El workflow solo escucha la creación de `nyx/qa-pallet-v7-107-20261218`, repositorio exacto y attempt 1, con credenciales no persistidas y alcance contents:read. Si Test avanzó o falla cualquiera de las tres comprobaciones de vigencia, no se adjuntan artefactos. No se repite tras error. Guardar originales solo un día. Envío al usuario solo tras decisión óptica independiente.

Las únicas descargas del flujo son el bundle oficial Godot 4.8 estable fijado mediante SHA-256 y las Actions ancladas por commit. La imagen Ubuntu 24.04 necesita Xvfb, xauth y Mesa ya disponibles; falta alguno, se detiene con RUNNER_REQUIREMENTS sin instalar paquetes. A-wide, B-wide y B-compact son los tres únicos procesos de captura, en serie, con entornos limpios y watchdogs. No hay navegador, export Web ni acceso a secretos. El índice y los objetos nuevos de Git, los guardados temporales y todo el render viven bajo runner temp privado.

Solo los seis PNG y `receipts.json` de lista fija se adjuntan. Tope individual 3,200,000 bytes H / 1,200,000 V y total 15,200,000 bytes efectivos; JSON crudo hasta 4096 bytes por estado. PNG sin texto/metadatos libres ni trailers: IHDR, sRGB opcional, IDAT consecutivos e IEND con CRC y zlib íntegros, dimensiones exactas 1056×594/320×568, RGB/RGBA de 8 bits y sin interlace. 1024 IDAT permiten incluso unos 782 trozos de 4 KiB al límite H (por encima de ~307 trozos de 8 KiB para un framebuffer H completo habitual); filas y descompresión tienen límites independientes. El validador distingue PNG recodificados con los mismos píxeles. Nunca sube logs crudos, perfiles, archivos privados, guardados ni scripts. En fallo, solo enum cerrado.
