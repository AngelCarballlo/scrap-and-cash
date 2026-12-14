<img src="docs/preview/harbor.jpg" width="900" alt="Entrada del desguace de día y de noche">

# Scrap & Cash

Controlas un robot de rescate con un imán y una prensa junto al agua. Cada partida reparte las piezas de forma distinta. Pulsa el imán o Espacio para atraer material durante 1,15 segundos. El imán básico se recarga en 6 segundos. Sigue las vías, recoge chatarra al pasar y reinvierte cada tanda en herramientas que alcanzan más, sacan más piezas y permiten llevar más carga.

**La dársena** abre el mapa hacia los lados y hasta el fondo del astillero. Hay 23 tipos de material, 76 focos de chatarra y ocho alijos en cuatro zonas. El mapa marca el objetivo: devolverle la corriente a la grúa. Cuatro alijos guardan sus componentes; los demás recompensan el desvío sin ser obligatorios. El del Muelle enciende su plataforma ferroviaria: [vende allí](docs/preview/06-relevo.jpg) con el mismo precio y la misma prensa, sin caminar hasta la Entrada. Al volver a ponerla en marcha, la grúa sirve de otro punto de venta y paga un 25 % más, además de las mejoras de planta.

Entra en la placa de la prensa con el saco cargado y se descarga automáticamente. De día puedes ampliar el equipo, contratar ayudantes y guardar material en el almacén. La caja fuerte está al lado de la prensa. Empieza con un tope de $1.200 y crece al abrir zonas; los cobros que no caben quedan pendientes. Por la noche los ladrones van a la caja y se llevan parte del efectivo si llegan. En la primera noche el robot duerme y la bobina está averiada. Toca a los intrusos para quitarles un punto de vida por toque. En la pestaña Guardia puedes instalar bobinas, focos y sirenas o reparar cada tramo con un cable y un tubo. Si cierras todas las brechas, tendrán que forzar la malla antes de entrar. Las misiones y encargos están en pausa; las zonas se abren procesando chatarra.

### Controles y equipo

Toca el suelo para caminar hasta un punto o arrastra desde cualquier parte del patio. Las flechas también sirven. El botón de acción y Espacio usan el imán o la maza según lo que tengas delante. Mayús activa el propulsor en la última dirección de marcha.

Tras comprar las primeras botas, Equipo ofrece tres niveles de imán, maza, botas y propulsor. El saco y las correas están en Planta. La maza abre seis atajos permanentes. El primer nivel rompe palés, el segundo añade rejas y el tercero permite romper también los motores. El plano marca los bloqueos pendientes.

### Primer turno

<img src="docs/preview/cabin.png" width="290" alt="Interior de la cabaña con cocina, cama y banco de trabajo">

La guía breve te lleva de la primera recogida a un cobro real y a las botas de $500. La tienda solo ofrece las botas hasta que te las equipas (+29 % de velocidad); las primeras ventas incluyen una prima que termina al llegar a la meta. Las piezas no reaparecen al vender: se reponen parcialmente al amanecer. Si te quedas sin energía, la guía del primer turno señala el cobertizo. Cruza la puerta para entrar en la cabaña. Acércate a la cama de la izquierda para cerrar el turno o sal por abajo para volver al patio. A cero de energía puedes caminar, pero no recoger ni trabajar. Al abrir el Taller y llegar al tercer turno puedes comprar una expendedora por $650; cada bebida cuesta $45 y recupera hasta 35 de energía. La primera noche anuncia al intruso y el amanecer muestra si se llevaron dinero.

<img src="docs/preview/07-primer-turno.jpg" width="760" alt="Primer turno real: guía de recogida, recibo de cobro, tienda de botas y alerta del intruso.">

Las ventas se cobran una vez terminada la tanda: ves las piezas entrar, el importe pendiente y el recibo al cobrar. Música y efectos se ajustan por separado.

### Abrir, mantener y defender

- **Vallas:** acércate al límite de una zona para ver el precio y sus requisitos. Paga en ese punto, no en la tienda.
- **Prensa:** solo se desgasta al procesar material, un punto por cada 18 kg. Arréglala rápido con una pieza común o haz una revisión con cable y tubo; admite piezas del almacén.
- **Caja fuerte:** el dinero visible es el que cabe en la caja. Si se llena, el resto del cobro entra cuando quede sitio. Desde el segundo día, en Guardia → Caja puedes reparar la bobina con dos cables y un tubo o comprar a Tuerca por $280. La bobina descarga sobre los ladrones cercanos. Tuerca persigue a los que cruzan la malla.

<img src="docs/preview/guardia.jpg" width="760" alt="La primera guardia, la defensa manual y la tienda del segundo día.">

## En la dársena

<table>
  <tr><th>Entrada</th><th>Alijo</th><th>Carta de la costa</th><th>Grúa restaurada</th></tr>
  <tr>
    <td><img width="220" src="docs/preview/01-entrada.jpg" alt="Vías, prensa y el operario en el patio costero"></td>
    <td><img width="220" src="docs/preview/02-hallazgo.jpg" alt="Un alijo recuperado, al otro lado de la furgoneta"></td>
    <td><img width="220" src="docs/preview/03-carta.jpg" alt="Mapa de la dársena con cuatro componentes y la grúa como objetivo"></td>
    <td><img width="220" src="docs/preview/05-activa.jpg" alt="Grúa en servicio recibiendo una carga"></td>
  </tr>
</table>

<img src="docs/preview/darsena.gif" width="280" alt="Recorrido real con joystick desde la prensa hasta un alijo oculto junto al agua.">

GIF y capturas del juego corriendo en Godot. Portada original renderizada en el mismo motor. No son capturas de iPhone.

## Juega en escritorio

Abre el proyecto con **Godot 4.8** y pulsa **F5**. Flechas para moverte y espacio para interactuar, o usa el ratón sobre los controles táctiles. El mapa se abre con su icono junto al turno.

GDScript, 3D original y guardado JSON local. Cinco pistas originales se funden al cambiar de zona o al caer la noche. Puedes quitar la música en Ajustes sin perder los efectos. Para regenerar los bucles: `python tools/score_coast.py` (NumPy y FFmpeg). Sin cuenta, servidor ni anuncios conectados. La dársena conserva el dinero, los materiales y las mejoras del desguace anterior. No usa ni sobrescribe la partida del antiguo puzle.

    godot --headless --path . --editor --import
    for test in tests/*.gd; do godot --headless --path . -s "$test" || break; done

Prueba gráfica y capturas:

    godot --path . --audio-driver Dummy --fixed-fps 30 -s tests/dawn_salvage_touch.gd
    godot --path . --audio-driver Dummy --fixed-fps 30 -s tools/intro_touch.gd -- /tmp/scrap-first-shift
    godot --path . --audio-driver Dummy --fixed-fps 30 -s tools/coast_touch.gd -- /tmp/yard-coast-shots
    godot --path . --audio-driver Dummy -s tools/coast_cover.gd
    python tools/coast_previews.py /tmp/yard-coast-shots /tmp/yard-coast-icon.png

La tipografía [Space Grotesk](assets/fonts/OFL.txt) va bajo SIL OFL. Publicar en App Store requiere exportación, firma y pruebas en iPhone.
