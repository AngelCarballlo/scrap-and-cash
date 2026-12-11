<p>
  <img src="docs/preview/cover.png" width="145" alt="Prensa 3D del juego, esmaltada en verde, con cinta y raíles amarillos">
</p>

# Scrap & Cash

**Entra con las manos vacías. Sal dueño del desguace.**

Mueve al operario por el patio: la chatarra se recoge al pasar, sin pulsar nada. Llévala a la prensa y cobra al terminar la tanda. La palanca, la cizalla y la pinza hidráulica amplían el alcance, sacan más piezas por pasada y permiten cargar más kilos. También abren el acceso a piezas más pesadas.

- **Cuatro zonas:** Entrada, Taller, Muelle y Prensa. Se abren con trabajo real, no con temporizadores. En la última aún te quedan pedidos y tres proyectos: separador magnético, blindaje y expedición.
- **Invierte en el patio:** paga las mejoras en el puesto. Aumenta la capacidad, anda más rápido, aprovecha mejor la energía o saca más dinero y ritmo de la prensa. Sin energía aún puedes trabajar más despacio; vuelve a llenarse al empezar el día.
- **De noche decide cómo proteger la máquina:** cierra voluntariamente después de procesar la cuota. Hay avisos por ambos accesos y, según avanzan los días, cambian los intrusos y pueden llegar varios por turno. Ahuyéntalos al acercarte o compra defensas. El daño vuelve más lenta la prensa, pero nunca te quita dinero cobrado ni herramientas. Una pieza común basta para empezar a repararla.
- **No tienes por qué hacerlo solo:** adopta un perro para recibir aviso antes, contrata ayudantes para recoger chatarra ligera de día y entrega pedidos desde el almacén. Los pedidos, las obras y el encargo de Vera muestran las piezas con sus imágenes y las cantidades.

## En el patio

<table>
  <tr><th>Chatarra a mano</th><th>Alimentar la prensa</th><th>Puesto de mejoras</th><th>Vigilar de noche</th></tr>
  <tr>
    <td><img width="220" src="docs/preview/01-patio.jpg" alt="Operario recogiendo chatarra al pasar, con un joystick superpuesto sobre el patio a pantalla completa"></td>
    <td><img width="220" src="docs/preview/02-prensa.jpg" alt="Prensa 3D procesando una tanda mientras el panel muestra el peso y el cobro pendiente"></td>
    <td><img width="220" src="docs/preview/03-mejoras.jpg" alt="Puesto físico con compra de palanca, saco, botas y correas de ahorro energético"></td>
    <td><img width="220" src="docs/preview/04-noche.jpg" alt="Aviso nocturno y primer intruso acercándose a la prensa protegida por un foco"></td>
  </tr>
</table>

<img src="docs/preview/crusher.gif" width="350" alt="El operario lleva chatarra a la prensa; la cinta recoge las piezas y la caja sube cuando la prensa termina.">

<img src="docs/preview/05-pedido.jpg" width="220" alt="Un pedido muestra la lata y el cable del juego junto a las cantidades; no hace falta leer los nombres.">

El GIF y las imágenes son capturas del **juego corriendo en Godot**. La portada es un render 3D original de la máquina. No son capturas de iPhone ni de una ficha publicada.

## Ejecuta el juego

**Godot 4.7 · GDScript · geometría original en Blender · JSON local.** No hay cuenta, servidor, publicidad conectada, ni ganancias en segundo plano. Se guarda la partida y la última copia válida en el dispositivo. La partida del puzle retirado no se importa ni se sobrescribe.

Desde la raíz del proyecto:

    godot --headless --path . --editor --import
    godot --path .

Controles de escritorio para probar: flechas para caminar y espacio para actuar, o ratón en los mismos controles del móvil. El icono de ajustes permite cambiar el sonido y activar el movimiento reducido. La salud de la prensa puede tocarse cuando estás cerca para reparar o cerrar el turno.

Pruebas:

    for t in walkover economy interruption energy raids projects yard_life layout; do
      godot --headless --path . -s tests/$t.gd || break
    done

Con sesión gráfica activa, la prueba reproducible usa eventos de pantalla y botón reales:

    godot --path . --audio-driver Dummy --fixed-fps 30 --script tools/yard_touch_proof.gd -- /tmp/scrap-yard-captures
    python tools/package_previews.py /tmp/scrap-yard-captures

La tipografía [Space Grotesk](assets/fonts/OFL.txt) va bajo SIL OFL. Los modelos y sonidos del patio son originales. La publicación todavía requiere exportación y firma en macOS, pruebas de controles y rendimiento en iPhone, y TestFlight.
