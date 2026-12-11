<p>
  <img src="docs/preview/cover.png" width="145" alt="Prensa 3D del juego, esmaltada en verde, con cinta y raíles amarillos">
</p>

# Scrap & Cash

**Entra con las manos vacías. Sal dueño del desguace.**

Controla al operario con el pulgar izquierdo. Mantén el botón derecho junto a la chatarra para recogerla. La verás crecer en tus brazos: llévala a la prensa, aliméntala y cobra al terminar la tanda. Empiezas moviendo latas y cables; la palanca, la cizalla y la pinza hidráulica te dan acceso a piezas cada vez más pesadas.

- **Cuatro zonas:** Entrada, Taller, Muelle y Prensa. Se abren con trabajo real, no con temporizadores. En la última aún te quedan pedidos y tres proyectos: separador magnético, blindaje y expedición.
- **Invierte en el patio:** paga las mejoras en el puesto. Aumenta la capacidad, anda más rápido, aprovecha mejor la energía o saca más dinero y ritmo de la prensa. Sin energía aún puedes trabajar más despacio; vuelve a llenarse al empezar el día.
- **De noche decide cómo proteger la máquina:** cierra voluntariamente después de procesar la cuota. Hay avisos por ambos accesos y, según avanzan los días, cambian los intrusos y pueden llegar varios por turno. Ahuyéntalos al acercarte o compra defensas. El daño vuelve más lenta la prensa, pero nunca te quita dinero cobrado ni herramientas. Una pieza común basta para empezar a repararla.
- **No tienes por qué hacerlo solo:** adopta un perro para recibir aviso antes, contrata ayudantes para recoger chatarra ligera de día y entrega pedidos desde el almacén. Vera pasa por el patio con un encargo propio.

## En el patio

<table>
  <tr><th>Chatarra a mano</th><th>Alimentar la prensa</th><th>Puesto de mejoras</th><th>Vigilar de noche</th></tr>
  <tr>
    <td><img width="220" src="docs/preview/01-patio.jpg" alt="Operario al alcance de una pila, cargando chatarra con el joystick y el control recoger visibles"></td>
    <td><img width="220" src="docs/preview/02-prensa.jpg" alt="Prensa 3D procesando una tanda mientras el panel muestra el peso y el cobro pendiente"></td>
    <td><img width="220" src="docs/preview/03-mejoras.jpg" alt="Puesto físico con compra de palanca, saco, botas y correas de ahorro energético"></td>
    <td><img width="220" src="docs/preview/04-noche.jpg" alt="Aviso nocturno y primer intruso acercándose a la prensa protegida por un foco"></td>
  </tr>
</table>

<img src="docs/preview/crusher.gif" width="350" alt="El operario lleva chatarra a la prensa; la cinta recoge las piezas y la caja sube cuando la prensa termina.">

El GIF y las cuatro imágenes son capturas del **juego corriendo en Godot**. La portada es un render 3D original de la máquina. No son capturas de iPhone ni de una ficha publicada.

## Ejecuta el juego

**Godot 4.7 · GDScript · geometría original en Blender · JSON local.** No hay cuenta, servidor, publicidad conectada, ni ganancias en segundo plano. Se guarda la partida y la última copia válida en el dispositivo. La partida del puzle retirado no se importa ni se sobrescribe.

Desde la raíz del proyecto:

    godot --headless --path . --editor --import
    godot --path .

Controles de escritorio para probar: flechas para caminar y espacio para actuar, o ratón en los mismos controles del móvil. El botón **?** abre la guía, el sonido y el movimiento reducido. La salud de la prensa puede tocarse cuando estás cerca para reparar o cerrar el turno.

Pruebas:

    for t in economy interruption energy raids projects yard_life; do
      godot --headless --path . -s tests/$t.gd || break
    done

Con sesión gráfica activa, la prueba reproducible usa eventos de pantalla y botón reales:

    godot --path . --audio-driver Dummy --fixed-fps 30 --script tools/yard_touch_proof.gd -- /tmp/scrap-yard-captures
    blender -b -P tools/build_crusher.py
    python tools/package_previews.py /tmp/scrap-yard-captures tools/crusher-review.png

La tipografía [Space Grotesk](assets/fonts/OFL.txt) va bajo SIL OFL. Los modelos y sonidos del patio son originales. La publicación todavía requiere exportación y firma en macOS, pruebas de controles y rendimiento en iPhone, y TestFlight.
