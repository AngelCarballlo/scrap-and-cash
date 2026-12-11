<p><img src="docs/preview/cover.png" width="145" alt="La prensa 3D del desguace costero, con el operario y las vías"></p>

# Scrap & Cash

Empiezas con un saco y una prensa junto al agua. Sigue las vías, recoge chatarra al pasar y reinvierte cada tanda en herramientas que alcanzan más, sacan más piezas y permiten llevar más carga.

**La dársena** abre el mapa hacia los lados y hasta el fondo del astillero. Hay 23 tipos de material, 76 depósitos, 16 pedidos y ocho alijos en cuatro zonas. El mapa marca el objetivo: devolverle la corriente a la grúa. Cuatro alijos guardan sus componentes; los demás recompensan el desvío sin ser obligatorios. El del Muelle enciende su plataforma ferroviaria: [vende allí](docs/preview/06-relevo.jpg) con el mismo precio y la misma prensa, sin caminar hasta la Entrada. Al volver a ponerla en marcha, la grúa sirve de otro punto de venta y paga un 25 % más, además de las mejoras de planta.

Entra en la placa de la prensa con el saco cargado y se descarga automáticamente. De día puedes ampliar el equipo, contratar ayudantes, adoptar un perro y despachar encargos con imágenes de lo que te piden. Por la noche, protege la máquina o invierte en defensas. Puedes cerrar un turno cuando hayas procesado su cuota; el daño no borra el equipo ni el dinero.

### Primer turno

La guía breve te lleva de la primera recogida a un cobro real y a las botas de $500. La tienda solo ofrece las botas hasta que te las equipas (+29 % de velocidad); las primeras ventas incluyen una prima que termina al llegar a la meta. Las pilas no reaparecen al vender: se reponen parcialmente al amanecer. Si te quedas sin energía, aparece **Cerrar turno** incluso lejos de la prensa. La primera noche anuncia al intruso y el amanecer muestra si la prensa sufrió daños.

<img src="docs/preview/07-primer-turno.jpg" width="760" alt="Primer turno real: guía de recogida, recibo de cobro, tienda de botas y alerta del intruso.">

Las ventas se cobran una vez terminada la tanda: ves las piezas entrar, el importe pendiente y el recibo al cobrar. Música y efectos se ajustan por separado.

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

    godot --path . --audio-driver Dummy --fixed-fps 30 -s tools/intro_touch.gd -- /tmp/scrap-first-shift
    godot --path . --audio-driver Dummy --fixed-fps 30 -s tools/coast_touch.gd -- /tmp/yard-coast-shots
    godot --path . --audio-driver Dummy -s tools/coast_cover.gd
    python tools/coast_previews.py /tmp/yard-coast-shots /tmp/yard-coast-icon.png

La tipografía [Space Grotesk](assets/fonts/OFL.txt) va bajo SIL OFL. Publicar en App Store requiere exportación, firma y pruebas en iPhone.
