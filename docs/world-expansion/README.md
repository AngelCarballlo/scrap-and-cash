# Scrap & Cash · Rework del mundo
> Diseño de expansión y prototipo v0.1. Primera entrega: cofres interactivos y recompensas. El nuevo trazado, vehículos y biomas todavía no están implementados. Arte de prototipo sujeto a segunda pasada.

## Visión
Cada zona desbloquea una nueva forma de trabajar, no solo más chatarra. El desguace inicial se amplía manteniendo sus máquinas, refugio, furgoneta y puerto del contrabandista. Las nuevas regiones tienen siluetas, iluminación, suelos, recursos y peligros inequívocos. Explorar merece la pena.

| Zona | Obra de acceso | Hallazgo principal | Peligro y ambiente |
|---|---|---|---|
| Patio central ampliado | Inicio | Robot, furgoneta, taller y puerto | Polvo, luces, vapor y caminos claros |
| Vertedero inundado | Construir puente con vigas y tableros | Pala cargadora reparable con cucharón gigante | Barro lento, agua tóxica señalizada, burbujas |
| Central eléctrica | Restaurar subestación y compuerta | Cintas y automatización de carga | Descargas anunciadas, vapor, ventiladores |
| Cementerio de barcos | Reconstruir pasarela con grúa | Embarcación y grúa magnética, islas | Corrientes, oleaje, lluvia, gaviotas |
| Montaña de hierro | Despejar derrumbe con maquinaria | Excavadora para desguazar vehículos enteros | Polvo y desprendimientos telegrafiados |

## Obras visibles
Antes de pagar se ve el destino y el acceso roto. Tras cumplir requisitos, se reproduce una secuencia breve y saltable en el propio mundo: llegan vigas, se colocan piezas, suenan herramientas, chispas y polvo, termina la estructura y se abre la ruta. Guardado atómico de la compra y obra final; al recargar jamás duplicar el pago ni dejar al jugador atrapado. Los peligros deben avisar con color, sonido y movimiento, permitir rutas seguras y no impedir vender carga.

## Vehículos
La pala cargadora es el primer gran premio: se conduce, recoge material por el frente, el cucharón se llena visualmente y los brazos hidráulicos levantan y vuelcan la carga en la trituradora. Capacidad inicial orientativa 300 kg, mejorable hasta 600; balancear frente a la mochila real de 8–38 kg y al rendimiento de la trituradora. Carga independiente, no añadirla mágicamente a la mochila. Guardar posición, carga y estado de reparación. Después, grúa marítima y excavadora para recursos no accesibles a pie. No anular el valor del robot: rutas estrechas y cofres requieren exploración a pie.

## Cofres y descubrimientos
- Los cofres dejan de abrirse por proximidad. Acércate y toca el objeto resaltado. Apertura con bisagra, chispas y aviso de recompensa. El modelo y animación son provisionales.
- Los cuatro componentes existentes de grúa/relé se preservan con sus índices, pago y desbloqueos. Los cuatro cofres opcionales dan mejoras exclusivas además del dinero.
- No hay lootboxes de pago, reaparición de cofres abiertos ni necesidad de abrir todos para avanzar. El guardado original `salvage` conserva la recogida; las cuatro mejoras se derivan de esas mismas marcas para respetar partidas antiguas.
- Futura segunda pasada: cofres escondidos en rutas secundarias, depósitos industriales que requieren herramienta, planos exclusivos de vehículos y accesorios, alijos raros y un registro de descubrimientos sin revelar posiciones secretas. Señales visuales sutiles, nunca flechas pintadas ni listas de tareas invasivas.

| Cofre opcional | Zona actual | Premio único adicional |
|---|---|---|
| Servomotor ligero | Entrada | +0,35 m/s a pie |
| Núcleo magnético | Taller | +0,16 m de recogida |
| Celda de guardia | Muelle | +2 energía/s por noche |
| Reactor auxiliar | Dársena | −8% de consumo de armas por nivel equivalente de reactor |

## Plan de implementación
1. Cofres interactivos, persistencia, recompensas, modelos/animación provisionales y pruebas. 
2. Prototipo del trazado ampliado y transición de puente, colisiones y compatibilidad de guardado.
3. Vertedero inundado vivo y pala cargadora funcional.
4. Central eléctrica, cementerio y montaña, cada uno con su vehículo o sistema, peligros y rutas.
5. Auditoría de economía, controles, FPS y arte. Capturas reales de Godot. No aprobar arte final por aprobar mecánicas.

## La Mandíbula y la red de tolvas

La prensa original del Desguace recibe tanto las ventas directas como los lotes enviados desde otros biomas. La mejora **Segunda entrada**, en Planta, permite dejar un lote local en espera mientras se procesa otro. No añade una prensa paralela.

| Estación | Transporte | Reparación única |
|---|---|---:|
| Vertedero | Teleférico | 320 |
| Central | Carro eléctrico | 650 |
| Cementerio | Carro eléctrico | 1.100 |
| Montaña | Teleférico | 1.800 |

Al reparar una estación, el dron instala la conexión hasta la prensa. La cámara lo sigue y vuelve al robot; se puede salir del plano moviéndose y el modo de movimiento reducido lo omite. La primera obra muestra cinco segundos de ayuda. Después no se vuelve a cobrar por enviar y el lote tiene el mismo valor que en la prensa principal. El saco y el cucharón de la pala pueden descargar. Las reparaciones, los lotes en viaje y la cola se conservan al continuar una partida compatible.

Los sonidos de la Mandíbula son cortos y separados por fase, con dos golpes alternos y sin bucle de fondo. Los transportes tienen señales distintas de salida para cable y carro.
