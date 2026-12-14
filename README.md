<p align="center">
  <img src="docs/preview/portada.png" width="100%" alt="Scrap &amp; Cash · Un desguace. Dos turnos. Un juego de Gherkin Games.">
</p>

<h2 align="center">De día haces caja. De noche la defiendes.</h2>

<p align="center">
  Un robot y una vieja prensa junto al mar.<br>
  ¿Cuánto vale toda esa chatarra? Lo suficiente para que alguien intente colarse esta noche.
</p>

<p align="center">
  <img src="docs/preview/11-patio.webp" width="32%" alt="El robot busca piezas entre las vías y la prensa del desguace">
  <img src="docs/preview/primera-noche.png" width="32%" alt="El robot duerme en la cabaña al comienzo de la primera guardia">
  <img src="docs/preview/11-guardia.webp" width="32%" alt="Guardia nocturna con el arsenal y la barra de jefe">
</p>

### Cada pieza cuenta

Recoge chatarra al acercarte, llena el saco y pisa la placa de la prensa para cobrar. Compra un imán para ampliar tu alcance de recogida. Con la primera paga llegan las botas. Con la maza puedes abrirte paso hasta los alijos de la dársena.

### Algo se mueve al otro lado de la valla

La primera noche, la bobina está rota y el robot duerme como un tronco. Te toca a ti. Desliza el dedo para lanzar tajos de plasma antes de que alcancen la caja.

### Cada noche cambia el negocio

Al amanecer, usa el dinero de las ventas para reparar brechas y poner en marcha tus defensas. Y por 280 monedas, **Tuerca** se queda a vivir contigo. De día te sigue entre los montones de metal. De noche persigue a quien se cuele.

### Un trato en el puerto

Repara el embarcadero del desguace. Cada tres noches vuelve el contrabandista. En su lancha puedes mejorar la cuchilla de plasma, la ametralladora y el lanzamisiles.

<p align="center">
  <img src="docs/preview/11-moto.webp" width="32%" alt="El protagonista conduce la moto por el desguace">
  <img src="docs/preview/11-mercader.webp" width="32%" alt="El contrabandista y su catálogo">
  <img src="docs/preview/11-pala.webp" width="32%" alt="La pala en el vertedero">
</p>

### Al otro lado del puente

Cruza el vertedero, recupera la central y busca cofres en el cementerio de barcos. El barco grúa recoge material sumergido. La excavadora trabaja en la montaña de hierro.

<details>
<summary>Arte de Scrappyard · integración en Godot</summary>

Las capturas de esta sección proceden de la escena jugable en Godot 4.8 a 390 × 844. La portada y la escena de descanso pertenecen a la versión anterior.

Del vertedero a la montaña

<p align="center">
  <img src="docs/preview/11-vertedero.webp" width="24%" alt="Pala en el vertedero">
  <img src="docs/preview/11-central.webp" width="24%" alt="Central y señal eléctrica">
  <img src="docs/preview/11-pecio.webp" width="24%" alt="Costado del pecio">
  <img src="docs/preview/11-montana.webp" width="24%" alt="Excavadora en la montaña">
</p>

El visor del contrabandista

<p align="center">
  <img src="docs/preview/11-neutral.webp" width="24%" alt="En reposo">
  <img src="docs/preview/11-unsure.webp" width="24%" alt="Duda">
  <img src="docs/preview/11-angry.webp" width="24%" alt="Enfado">
  <img src="docs/preview/11-mercader.webp" width="24%" alt="Alegría">
</p>

Construcción del puente

<p align="center">
  <img src="docs/preview/11-paso0.webp" width="24%" alt="Puente, fase 0">
  <img src="docs/preview/11-paso1.webp" width="24%" alt="Puente, fase 1">
  <img src="docs/preview/11-paso2.webp" width="24%" alt="Puente, fase 2">
  <img src="docs/preview/11-paso3.webp" width="24%" alt="Puente, fase 3">
</p>

Los modelos de [Scrappyard](scripts/scrappyard.gd) usan las mallas biseladas y materiales de [World](scripts/world.gd). El frente local es +Z y el eje vertical es +Y. La presentación consume los estados de la partida.

| ID | Nodo o pivote |
| --- | --- |
| C01 / P01 | La lancha desplaza a C01. Visor y Shoulder controlan expresión y saludo. |
| C02 / C03 | Head, Body y carry_socket del protagonista. DogHead, DogBody, DogTail y cuatro caderas en el esqueleto de Tuerca. |
| C04 | carry_socket inclina la caja y su carga a la vez. |
| V01 | Handlebar orienta el tren delantero. Rider acompaña la inclinación del chasis. |
| V02 | Joint articula el frontal y Bucket recibe la elevación y el vuelco. |
| V03 / V04 | Turret gira sobre Y. Grab desciende por el eje local Y. |
| A01–A03 | La tienda instancia los modelos de guardia y conserva las luces de nivel. |
| M01 | El glifo de precios y las dos caras de la moneda comparten cash.svg. |

Para comprobar la escena, ejecuta `godot --headless -s tests/scrappyard.gd` después de importar el proyecto. Para generar la serie de capturas con pantalla disponible, ejecuta `godot --rendering-method gl_compatibility --resolution 390x844 -s tools/hud_preview.gd -- /tmp/hud-preview`. La salida incluye muestras de ocho fotogramas y memoria estática de Godot. Estas medidas dependen del equipo.

</details>

---

<p align="center">
  <strong>Scrap &amp; Cash</strong> &nbsp; · &nbsp; Incremental 3D y defensa de torres &nbsp; · &nbsp; Táctil y escritorio<br>
  <sub>Abre el proyecto en Godot 4.8 y pulsa F5 para jugar. &nbsp; · &nbsp; <a href="assets/fonts/OFL.txt">Space Grotesk · SIL OFL</a></sub>
</p>
