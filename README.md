# Scrapyard

**La chatarra que recoges de día paga las defensas que necesitas de noche.**

Explora una isla industrial abandonada con un pequeño robot. Convierte la chatarra en monedas en **La Mandíbula**, dale una segunda vida a sus máquinas y protege tu recaudación cuando caiga el sol. Un juego incremental 3D de **Gherkin Games**.

[**Jugar a Scrapyard**](https://gherkin-games.cream-raven-3881.chatgpt.site/play/scrap-and-cash/) · [Probar Scrapyard Test](https://gherkin-games.cream-raven-3881.chatgpt.site/play/scrappyard-test/) · [English](README.en.md)

![El robot junto a la noria y la pasarela de Acequia, en una isla rodeada de mar](docs/screenshots/acequia.webp)

<sub>Acequia, una de las instalaciones del archipiélago. Captura de Scrapyard Test.</sub>

## De una mochila a un desguace en marcha

- **Recoge y vende.** Pasa por encima de la chatarra para llenar la mochila. Decide qué piezas guardar y cuáles vender en la prensa.
- **Recupera máquinas y abre caminos.** Repara la moto para moverte más rápido y usa la pala para recoger montones. Amplía el patio, encarga trabajos a robots recolectores y conecta los cargamentos de otras zonas con La Mandíbula.
- **Aguanta hasta el amanecer.** Refuerza el perímetro, consigue ayuda de Tuerca y combina las defensas con tus propias armas para frenar las incursiones.

## Qué puedes probar en Test

Recorre el Desguace, el Vertedero inundado, la Central eléctrica, el Cementerio de barcos, la Montaña de hierro y el archipiélago. Atraca en sus muelles, entra en instalaciones como Bombeo o Aparejos y acciona sus mecanismos para cambiar lo que hay fuera. Los cofres de exploración desbloquean mejoras permanentes.

![Fundición, Dínamo y Taller de Robótica reconstruidos frente al robot y sus piezas](docs/screenshots/talleres.webp)

<sub>Los talleres del Desguace. Captura de Scrapyard Test.</sub>

La Fundición fabrica defensas, Robótica monta recolectores y el Dínamo usa rotores para recuperar energía al procesar la carga de la mochila. La muralla cambia de aspecto al mejorarla. Cada nivel de botas tiene su propia señal de carga y aterrizaje. En las guardias nuevas, cuando la Araña sabotea la Torre o la Bobina, una cruz marca la defensa bloqueada.

<img src="docs/screenshots/guardia.webp" width="320" alt="Vista vertical de una guardia nocturna; una cruz coral señala la defensa bloqueada">
<br><sub>Guardia nocturna. Captura de Scrapyard Test.</sub>

## Controles rápidos

| | Táctil y ratón | Teclado |
| --- | --- | --- |
| Moverse | Toca o haz clic en el suelo, o arrastra para dirigir al robot. | Flechas. |
| Interactuar | Toca o haz clic en el objeto. | Espacio para la acción cercana. |
| Saltar, con las botas desbloqueadas | Mantén pulsado sobre el suelo, arrastra en la dirección del salto y suelta. | Mayús para saltar en la dirección en la que miras. |
| Mochila y pausa | Iconos de la mochila y de pausa. | B y Esc, respectivamente. |

De noche, selecciona un arma en pantalla: desliza para cortar, mantén pulsado para disparar o toca para lanzar, según el arma elegida.

<details>
<summary>Versiones y desarrollo</summary>

**Scrapyard** publica la rama `main`; **Scrapyard Test** publica la rama `test`. El apartado «Qué puedes probar en Test» describe la versión de pruebas. Las capturas son de distintas compilaciones de Test (#96, #100 y #104), no de Estable. Esta edición se comprobó con [Test en #104](https://github.com/AngelCarballlo/scrap-and-cash/pull/104) y [estable en `7fea4a8`](https://github.com/AngelCarballlo/scrap-and-cash/commit/7fea4a8edeb7ad49e7d3bcae132f69253d724773). En el navegador necesitas WebGL 2; iniciar sesión habilita el guardado web. Las dos versiones tienen partidas separadas.

Para abrir la rama Test en local necesitas **Godot 4.8 estable** (Compatibility), Git, Bash, `unzip` y FFmpeg con los codificadores `libtheora` y `libvorbis`.

```bash
git clone --branch test https://github.com/AngelCarballlo/scrap-and-cash.git
cd scrap-and-cash
bash tools/prepare_cinematics.sh
godot -e --path .
```

Pulsa **F5** en Godot. En Linux, tras importar el proyecto y con `timeout` disponible, puedes pasar las pruebas con `GODOT=godot bash tools/test.sh`. El lanzador web usa las exportaciones generadas por [el workflow de estable](.github/workflows/browser-build.yml) y [el de Test](.github/workflows/browser-build-test.yml).

[Créditos de modelos](assets/perimeter/CREDITS.md) · [Licencia de Space Grotesk](assets/fonts/OFL.txt)

</details>
