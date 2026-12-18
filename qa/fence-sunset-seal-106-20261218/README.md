# Scrapyard Test #106 · Valla al anochecer · QA nativa de una sola ejecución
Base **A:** `0907168e2a2c040916ec444f329c2ca4c07fb653` / `058a986e71a1eb93af64142a1e85ea19e78e2042`.
**B:** el mismo Test más el parche V2 original, sin adaptación alguna a Cofres:
`dfc451c4deb82b1cd57e346ced9063ba157e9afc`. Solo difieren Yard y su prueba.
Estable no interviene. No mezclar esta rama QA. Mantener branch único sin reintentos.

Activa solo el primer push que cree `nyx/qa-fence-sunset-seal-106-20261218`, con padre directo A exacto y mientras Test sigue siendo A. No usa secretos ni escribe en el repositorio. Salta si el anclaje es obsoleto; no reutilizar manualmente la rama. Dos copias aisladas del juego en Godot 4.8 (archivos nativos Linux, no un navegador) y dos casos cada una, cuatro capturas máximo, una salida validada de hasta 6 MB más recibos numéricos. Ni logs ni partidas se publican como artefacto. No equivale a verificación Safari/iPhone.

## Qué estamos comparando

- Vertical 320×568, movimiento normal: panel fijo oeste original, z=11,45. Horizontal 1056×594, movimiento reducido: panel fijo oeste ampliado, z=13,45. A y B usan el mismo panel **dentro de cada par** y mismo gesto táctil por coordenadas de la escena, pulsado 1 s y arrastrado 68 px cuando quedan .25 s de día.
- El juego salva normalmente tras el cambio a noche y se vuelve a crear `Main` desde el archivo de la prueba. Se deja correr la noche real; la única toma es en el día 7 a 1,50 s, sin tocar iluminación, niebla, malla, HUD, ni coordenadas del robot.
- Para evitar que la cámara de seguimiento centre al robot por igual, fijamos al momento del disparo la pose/fov de la propia cámara de juego antes de saltar. Es idéntica en cada par. Se declara como «misma cámara fijada para comparar»; no afirmar que el juego congela su cámara o que la posición se cambió al grabar.
- El guion congela el estado del juego, espera `frame_post_draw` y guarda un solo PNG del viewport raíz con el HUD. El sellado verifica el tamaño, integridad, digest, recibos, misma luz, semilla, fase, relojes, cámara y los cuatro casos válidos. La salida requiere igualmente lectura del revisor: si el contacto no se reconoce detrás de la valla, no mandar las imágenes como prueba. Aprobar fotografía y aprobar mecánica son cosas distintas.
- No mostrar estas capturas como validación de puertas, paredes recién reparadas ni de guardados históricos. El panel fijo se elige porque una puerta puede abrir de nuevo al amanecer. Estos casos adicionales solo tienen pruebas funcionales.

Límite de transporte: los bloques IDAT de Godot suelen medir 8192 bytes. El límite de chunks cubre el tope de 1.500.000 bytes por imagen, sin ampliar bytes, tamaño ni metadatos. En caso de rechazo, la salida de diagnóstico consiste solo en el caso fijo y un código de error cerrado. Nunca se emiten los valores originales ni se adjuntan capturas fallidas. El rechazo de una ejecución anterior no acredita que el límite de chunks fuera la causa en esa ejecución; no se reintenta automáticamente.
