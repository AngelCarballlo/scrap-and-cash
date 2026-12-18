# Cofres: mejoras permanentes

Los 19 índices de salvamento conservan posición, acceso, restricciones de herramientas y significado en los guardados. Abrir un cofre fija su bit una sola vez. Los ya abiertos conservan dinero, objetos y progreso; las mejoras nuevas se leen de esos mismos bits, sin reaparecer ni volver a cobrar. El objeto del cercado no se concede en partidas nuevas: el aviso decía «válvula», pero añadía un radiador. Los repuestos de la barcaza son una misión de transporte aparte, no un cofre de salvamento; no cambian.

## Catálogo de revisión

| ID | Antes (además del efecto anterior) | Mejora que se instala al abrir |
| -: | --- | --- |
| 0 | 48 monedas | **Rodamientos de carga**: hasta un 74% menos de lastre de mochila, mantiene el +0,15 m/s y la primera pieza de grúa. |
| 1 | 145 monedas | **Regulador de prensa**: +10% de ritmo de trituración y segunda pieza de grúa. |
| 2 | 325 monedas | **Relé del muelle**: −10% de tiempo al extraer, relé y tercera pieza de grúa. |
| 3 | 615 monedas | **Acople magnético**: +10 cm de recogida y cuarta pieza de grúa. |
| 4 | 32 monedas y +0,35 m/s | **Servomotor ligero**: +0,60 m/s a pie. |
| 5 | 90 monedas y 16 cm de recogida | **Núcleo magnético**: +28 cm de recogida. |
| 6 | 228 monedas | **Celda de guardia**: +2 energía/s en la defensa nocturna. |
| 7 | 404 monedas | **Reactor auxiliar**: −8% de consumo de armas. |
| 8 | 404 monedas | **Cucharón eficiente**: −15% de batería de la pala y su plano. |
| 9 | 228 monedas | **Bomba de extracción**: +15% de ritmo de extracción naval y plano de bodega. |
| 10 | 90 monedas | **Garras de tracción**: +8 puntos de agarre en barro y plano de agarre. |
| 11 | 404 monedas | **Pinza de caudal**: +15% de ritmo de extracción en excavadora y plano de carga. |
| 12 | 75 monedas y un radiador (el texto decía «válvula») | **Bobina de salto**: +45% de velocidad de carga del gesto. No otorga las botas ni extiende el salto máximo. |
| 13 | 210 monedas | **Marcha larga**: +20% de velocidad en moto. No repara la moto ni cambia los controles, la fricción ni la mochila. |
| 14 | 104 monedas | **Regulador de caldera**: +20% de aceleración del barco. |
| 15 | 104 monedas | **Baliza de recalada**: +12% de venta naval, un margen permanente, no una entrega de monedas al abrir. |
| 16 | 104 monedas | **Veleta de deriva**: +20% de giro del barco. |
| 17 | 135 monedas | **Quilla de salina**: la carga frena la mitad. |
| 18 | 135 monedas | **Filtro de juncos**: +10% de velocidad del barco. |

No se cambian los precios, recetas, bases de energía ni condiciones de acceso. La reparación de la grúa sigue requiriendo sus cuatro piezas. Los planos desbloquean la opción de compra, no regalan el equipo de la tienda. La reducción de lastre no altera el tamaño de la mochila. La marcha de la moto no modifica la velocidad de peatón, pala, excavadora ni barco.

## Puesta en escena

Al salir del taller recién arreglado se abre primero la barrera, enciende la luz de acceso y sube la bandeja con el cofre desde el suelo. El gesto hacia cualquier sitio devuelve la cámara al jugador sin revertir el resultado. Al tocar, se abre el pestillo, gira la tapa alrededor de la bisagra y sube brevemente la pieza que representa la mejora. Al terminar, el cofre desaparece. El movimiento reducido elimina el desplazamiento de cámara, la animación y las partículas, pero conserva la mejora y la misma confirmación breve. No hay un menú, espera para abrir, moneda secundaria ni otro aviso para cerrar.

El aviso de cobro muestra el retrato de la misma pieza que acaba de salir del cofre, su nombre y una línea con el efecto principal. La marca GRÚA o PLANO identifica los desbloqueos adicionales. El lector de pantalla recibe el nombre, efecto y tipo de desbloqueo. No hay que tocar el aviso para continuar; no reaparece en una partida guardada. Los 19 retratos se hornean una vez desde las mallas del juego: `godot --headless --path . --script tools/bake_cache_portraits.gd`. En el móvil se dibuja una textura estática, no otro escenario 3D.

## Comprobaciones

- `tests/chest_upgrade_rewards.gd`: 19 efectos medidos por separado antes, después de abrir y tras recargar, con la reja del núcleo N2; mochila y suelo llenos, caja intacta, repetición, partidas anteriores (grúa y mar incluidas), lastre, marcha y carga de salto.
- `tests/chest_reveal.gd -- [small|portrait|wide]`: entrada y salida reales de taller, barrera→cofre, cámara, apertura, texto, controles, retirada del cofre y movimiento reducido. El test prepara un resultado de taller reproducible (no es una prueba del minijuego).
- `tests/economy.gd -- --cache-tour`: recorrido a pie sin dinero añadido; conserva botas en día 1, reparación del puerto en día 2 y apertura legal de los biomas. En el recorrido medido, la barcaza pasó del día 13 con 633 monedas ya disponibles al día 15 con 140 iniciales y dos viajes para vender. El umbral de 350 monedas se conserva. La ruta normal sin cofres mantiene sus tiempos.
- `tests/cache_rewards.gd`, `tests/jump_boots.gd`, `tests/blueprints.gd`, `tests/economy.gd`, `tests/siding_district.gd`, `tests/archipelago.gd` y `tests/bike_pickup.gd`: progresión, ventas normales, planos, cruces y control del vehículo.
- `tools/chest_preview.gd -- <directorio> [small|portrait|wide]`: ocho capturas de partida deterministas para comparar el mismo taller y cofre exterior sobre base y candidato. No sintetiza imágenes.
