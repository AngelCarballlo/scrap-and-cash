<h1 align="center">Scrappyard</h1>
<p align="center"><strong>De día haces caja. De noche la defiendes.</strong></p>
<p align="center">
  <a href="https://gherkin-games.cream-raven-3881.chatgpt.site/play/scrap-and-cash/"><strong>Jugar en el navegador</strong></a>
  · <a href="README.en.md">English</a>
</p>

![El desguace costero, con La Mandíbula, el almacén, la tienda y la casa bajo una misma cubierta](docs/preview/store/01-patio-norte.webp)

Empiezas con un saco, una prensa y un desguace junto al mar. Recoge metal, lleva la carga a **La Mandíbula** y decide en qué gastas lo que saques: ¿una mejora que te haga ganar más mañana o la valla que tiene que aguantar esta noche?

## Capturas

<table>
  <tr>
    <td width="50%" align="center"><img src="docs/preview/store/02-teleferico.webp" alt="La obra del teleférico del vertedero en una cinemática sin interfaz"><br><strong>Abre rutas por la isla</strong><br>Un teleférico para sacar metal del vertedero.</td>
    <td width="50%" align="center"><img src="docs/preview/store/03-pala.webp" alt="El robot conduce la pala cargadora por el vertedero"><br><strong>Carga el cucharón</strong><br>Recoge con la pala lo que no cabe en el saco.</td>
  </tr>
  <tr>
    <td width="50%" align="center"><img src="docs/preview/store/04-carro.webp" alt="Carro eléctrico junto a su tolva en la central"><br><strong>Envía chatarra a casa</strong><br>Repara la tolva una vez. Los envíos son gratis.</td>
    <td width="50%" align="center"><img src="docs/preview/store/05-noche.webp" alt="Guardia nocturna del desguace ante un ataque a la caja fuerte"><br><strong>Aguanta hasta el amanecer</strong><br>Defiende la caja cuando los ladrones cruzan la valla.</td>
  </tr>
</table>

## Qué vas a hacer

- **Levanta el negocio.** Empieza recogiendo a pie. Compra botas e imán, contrata un robot recolector o amplía la prensa para dejar otra carga en cola.
- **Deja de hacer viajes en vacío.** Repara puentes, recupera vehículos y conecta los biomas a la prensa central por teleférico o carro eléctrico. Solo pagas por reparar la instalación.
- **Que no se lleven la recaudación.** Refuerza la valla, busca a Tuerca y defiende el patio desde arriba cuando caiga la noche.

**Simulación de desguace · Incremental 3D · Defensa nocturna · Táctil y teclado**

La demo se juega en el navegador. En Gherkin Games puedes continuar con tu cuenta o empezar una partida nueva como invitado. La portada muestra el [patio norte publicado](https://github.com/AngelCarballlo/scrap-and-cash/commit/b001831e675a554eaf234dabc4f7459b6c03152a); las cuatro capturas de la galería son de la [versión anterior](https://github.com/AngelCarballlo/scrap-and-cash/commit/33e67340a59ef96b4f0c656dc8d72fffcc9313e9).

<details>
<summary>Para desarrolladores</summary>

**Robots recolectores.** Toca un robot o entra en «Órdenes y mejoras» en la tienda. Asigna un bioma y elige «Todo» para alimentar la Mandíbula (los biomas externos necesitan una tolva reparada) o una pieza para guardarla sin venderla. En la tienda puedes montar pala, velocidad, batería y carga con materiales. Cambiar una orden con el robot cargado no desvía la entrega que ya está en camino.

Para preparar las cinemáticas en local, instala FFmpeg con Theora y Vorbis y ejecuta `bash tools/prepare_cinematics.sh` antes de importar el proyecto en Godot. La intro se reproduce en una partida nueva; la Central despierta por separado al cobrar la primera moneda. La escena de la moto se reproduce al confirmar su primera reparación.

Abre `project.godot` con Godot 4.8 y pulsa F5. Para las pruebas: `GODOT=/ruta/a/godot bash tools/test.sh`.

[Mapa y biomas](docs/world-expansion/README.md) · [Defensa nocturna](docs/night-combat/README.md) · [Robot protagonista](docs/WORKER.md) · [Fuente Space Grotesk](assets/fonts/OFL.txt)

</details>
