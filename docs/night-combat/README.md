# Scrap & Cash · Guardia nocturna
> Diseño de expansión | Gherkin Games | Rama `feature/night-arsenal`  
> **Estado: prototipo jugable v0.1 · arte provisional.** El objetivo de esta versión es validar controles, progresión y combate, no fijar la calidad gráfica final. Las ilustraciones SVG son conceptos; las capturas de Godot son renders reales del prototipo, no arte final.

## Nota de producción artística

**Pendiente de una segunda pasada artística (Astra):** los iconos de las tres armas, modelos y siluetas de enemigos y jefes, contrabandista y lancha, animaciones de combate y muertes, partículas, sonido y HUD nocturno son prototipos reemplazables. Los iconos deben representar literalmente el objeto adquirido (cuchilla, ametralladora y misil), compartir lenguaje visual y conservar legibilidad en tamaño móvil. La nueva pasada deberá conservar los gestos, reglas, precios, guardados y progresión salvo cambios de balance deliberados. No confundir la aprobación de las mecánicas con la aprobación del acabado gráfico.

<p align="center"><img src="../preview/portada.png" width="100%" alt="Scrap & Cash"></p>

## 01 · Visión
**De día haces caja. De noche la defiendes. Al amanecer recoges el premio.**
La defensa deja de consistir en pulsar repetidamente enemigos. El jugador usa gestos diferentes para cada arma, toma decisiones sobre energía, calor y recarga, y mantiene su inversión diurna en vallas, Tuerca y defensas automáticas. Sin combos por ahora. Sin menús de mantenimiento ni recetas de reparación.

Durante la defensa, el jugador es una presencia invisible sobre el desguace. Los ataques manuales llegan desde arriba y el terreno no los bloquea. Las defensas automáticas sí conservan sus modelos y posiciones en el suelo.

<p align="center"><img src="../preview/patio.png" width="32%" alt="Patio actual"><img src="../preview/primera-noche.png" width="32%" alt="Cinemática actual"><img src="../preview/ronda.png" width="32%" alt="Defensa actual"></p>
<sub>Capturas de referencia del juego previo a la expansión.</sub>

## 02 · Dirección visual e interfaz
![Concepto del HUD nocturno](hud.svg)

Vista cenital despejada. La caja y el dinero siguen siendo el centro de la noche. Arriba, una pieza de UI industrial redondeada en azul petróleo con luna, tres segmentos de oleada y sol. Los segmentos completados son verdes; el activo es ámbar y avanza con su progreso. La alerta de jefe solo aparece cuando corresponde. Abajo, una barra de energía verde/ámbar/roja y tres botones ilustrados de arma. Selección naranja, arma bloqueada apagada con candado, calor/recarga integrados. Sin textos de PC, sin botones de combos, sin paneles flotando por todo el escenario. Mantener el sistema existente de ajuste de textos, tamaños táctiles y zonas seguras. Respetar reducción de movimiento, sonido y rendimiento móvil.

## 03 · Arsenal
![Conceptos del arsenal](arsenal.svg)

| Arma | Control táctil | Base | Nivel II | Nivel III |
|---|---|---|---|---|
| Cuchilla de plasma | Deslizar para atravesar enemigos; no cuenta pulsar quieto | Gratis, 2 daño, 5 energía | $350, 3 daño, 4 energía | $850, 4 daño, 3 energía, mayor anchura |
| Ametralladora | Mantener y arrastrar para seguir objetivos | $1.500, 1 daño por bala, calor y consumo mínimo | $650, más daño y cadencia | $1.450, más daño, cadencia y menor calor |
| Lanzamisiles | Tocar el terreno y anticipar la posición | $3.500, 6 daño, 30 energía, recarga 3,4 s | $1.200, 8 daño, radio y aturdimiento mayores | $2.400, 10 daño, recarga 2,6 s |
Los precios y parámetros son iniciales para playtesting, no definitivos.

- **Cuchilla**: estela de plasma que responde al gesto, varios enemigos por trayectoria, ancho proporcional al nivel, retroalimentación al impactar.
- **Ametralladora**: trazadoras, retroceso, casquillos y pequeños impactos; si llega a 100% de calor se bloquea hasta enfriarse al 35%.
- **Misil**: retícula de aviso, vuelo visible, impacto tras 0,55 s, explosión en área de 2,45–3,35 m, desplazamiento y aturdimiento de 1,25–1,75 s.
- **Energía común**: 100/140/200/280 según batería diurna. Regeneración base 12/s. Se rellena al comenzar una noche. Nunca consume la batería del turno diurno.
- **Impactos y muertes**: lenguaje cartoon, efectos distintos por arma, caída de la silueta, piezas estilizadas y partículas rojas opcionales, manchas discretas con límite de cantidad. El misil debe empujar incluso si el objetivo sobrevive. Objetivo de acabado: sonidos diferenciados, vibración breve, animaciones de caída y efectos de plasma/explosión sin tapar otros enemigos. Sin realismo anatómico.
- Sin combos ni multiplicadores de puntos.

## 04 · Puerto y contrabandista
![Concepto del muelle y mercader](port.svg)

El muelle del contrabandista está en la costa sureste del Desguace, fuera de la valla y junto al amarre del jugador. Tras las botas del día 1, se puede reparar por **120 monedas** desde el día 2. El puente al oeste no se abre hasta que el muelle esté reparado. Las partidas con el puente ya abierto no retroceden. El comerciante visita el puerto al amanecer los días **3, 5, 7…**, con o sin reparación. En el primer encuentro lanza una llave inglesa: el robot la esquiva sin recibir daño y el contrabandista le habla de la motillo del Vertedero antes de abrir la tienda.

El comerciante es un robot alto, delgado, sospechoso, con sombrero y gabardina hecha de chapas. Llega en lancha con cajas y luz ámbar; muelle y barco deben ser objetos 3D reales. La interacción es tocar el objeto iluminado, igual que las demás estaciones. El catálogo base permanece estable: armas y niveles; más adelante una oferta especial rotatoria (módulo de refrigeración, plasma o explosión) sin introducir materiales de reparación ni compras aleatorias obligatorias.

## 05 · Enemigos normales
| Tipo | Papel | Respuesta |
|---|---|---|
| Ladrón | Ataques básicos en grupos | Cuchilla o fuego sostenido |
| Bruto | Más vida y daño de valla | Fuego concentrado |
| Velocista | Impulso de velocidad | Anticipación, misil o defensa eléctrica |
| Saboteador | Rompe la valla más rápido | Priorizarlo antes de llegar |
| Acorazado | Absorbe impactos iniciales | Misil, fuego sostenido |
Los modelos y siluetas existentes se conservan; se añadirán animaciones de reacción claras y señales de ataque.

## 06 · Tres jefes
![Conceptos de los jefes](bosses.svg)

| Noche | Jefe | Mecánica | Botín garantizado si cae |
|---|---|---|---|
| 5 | **El Demoledor** | Lento, gran martillo, golpes de valla muy fuertes; objetivo final: ataque de área telegrafiado | Blindaje reforzado y $400 |
| 10 | **La Araña** | Veloz, salta la valla; objetivo final: interrupción breve de defensas eléctricas | Núcleo energético y $500 |
| 15 | **El Rey de la Chatarra** | Escudo reforzado; objetivo final: embestida, refuerzos y fases según vida | Reactor de armas y $600 |
Desde noche 20 repiten en ese orden con más vida y dificultad. Entran en tercera oleada; señal previa, música y barra de vida diferenciada previstas. No garantizamos la victoria por tener un arma: primera guardia siempre superable con cuchilla, y jefes evitables mediante priorización, precisión y defensas. Balancear mediante sesiones reales, no solo simulación.

## 07 · Botín y economía
El jefe derrotado deja una caja física en el desguace para recoger durante el día siguiente. No se pierde al cerrar la app; permanece hasta recogerla y no se puede cobrar dos veces. Dinero y módulo permanente; niveles de módulo hasta 3. El blindaje reduce daño de valla, el núcleo añade 2 energía/s por nivel y el reactor reduce consumo 8% por nivel. Caja llena: excedente mediante el sistema de cobro pendiente. Futuro: brutos y saboteadores pueden dejar chatarra rara o dinero con baja probabilidad, independiente de la mejora de arma. Sin combos ni botín de pago.

## 08 · Ritmo, dificultad y calidad
- Guardias cortas, tres oleadas, 42 s de simulación actual como referencia; noches de jefe pueden ampliarse tras pruebas.
- La primera cinemática mantiene la destrucción de valla y enseña a deslizar. Sin arma bloqueada necesaria para sobrevivir.
- La economía se ajusta al límite de caja por zona y a los ingresos reales; no obligar a reparar muelle antes de comprar botas.
- Los módulos solo mejoran el combate; no modifican materiales ni reparaciones.
- Defensas automáticas continúan funcionando durante todo el combate. Los enemigos reciben daño real, no meros efectos visuales.
- Guardado compatible con partidas anteriores: niveles de armas, puerto, inventario de botín, módulos y registro de acciones de noche. Simulación fija de 30 Hz; al cargar se reconstruye la noche desde el inicio.
- Rendimiento: recursos reutilizados, número limitado de partículas, sin cuerpos persistentes ilimitados, sin físicas pesadas por cada partícula. Controles táctiles y ratón equivalentes. No disparar al pulsar la UI.

## 09 · Implementación y criterios de aceptación (prototipo v0.1)
| Entrega | Alcance | Estado inicial |
|---|---|---|
| A | Gestos, tres armas, energía, calor, recarga, HUD y guardado | Prototipo en código |
| B | Puerto 3D, comerciante y compra de niveles | Prototipo en código |
| C | Rotación de jefes, módulos y botín físico | Prototipo en código |
| D | Efectos/muertes diferenciados, audio, vibración, barra de jefe y habilidades | Prototipo implementado; acabado artístico y ofertas rotatorias pendientes |
| E | Pruebas ampliadas, render de Godot, balance y auditoría visual | Validación automatizada y render realizados; móvil físico y auditoría artística definitiva pendientes |
No fusionar hasta comprobar la rama. Las pruebas deben cubrir primera noche, consumo/regeneración, deslizamientos, disparo sostenido, misil demorado, aturdimiento, persistencia, calendario del mercader, jefes 5/10/15 y recogida única. CI añade `tests/night_arsenal.gd`; el renderizador captura puerto, tienda y HUD nocturno. Las capturas anteriores de esta página no se hacen pasar por el prototipo.
