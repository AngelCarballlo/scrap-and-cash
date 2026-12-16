<h1 align="center">Scrappyard</h1>
<p align="center"><strong>Make a living by day. Defend it by night.</strong></p>
<p align="center">
  <a href="https://gherkin-games.cream-raven-3881.chatgpt.site/play/scrap-and-cash/"><strong>Play in your browser</strong></a>
  · <a href="README.md">Español</a>
</p>

![The coastal scrapyard with The Jaw, warehouse, shop and cabin under one roof](docs/preview/store/01-patio-norte.webp)

You start with a sack, a press and a yard by the sea. Gather scrap, feed **The Jaw** and decide what to do with the cash. Buy an upgrade that earns you more tomorrow, or fix the fence that has to hold tonight.

## Screenshots

<table>
  <tr>
    <td width="50%" align="center"><img src="docs/preview/store/02-teleferico.webp" alt="Building the freight cableway, with the interface out of the way"><br><strong>Open routes across the island</strong><br>Haul scrap out of the dump by cableway.</td>
    <td width="50%" align="center"><img src="docs/preview/store/03-pala.webp" alt="The robot drives the wheel loader through the dump"><br><strong>Fill the bucket</strong><br>Use the loader for the scrap your sack can't carry.</td>
  </tr>
  <tr>
    <td width="50%" align="center"><img src="docs/preview/store/04-carro.webp" alt="The electric cart at its hopper in the power station"><br><strong>Send scrap back home</strong><br>Repair the station once. Shipping is free.</td>
    <td width="50%" align="center"><img src="docs/preview/store/05-noche.webp" alt="Night watch at the scrapyard as thieves attack the safe"><br><strong>Hold out till sunrise</strong><br>Protect the safe when thieves get through the fence.</td>
  </tr>
</table>

- **Build up your yard.** Start on foot, then buy better gear, hire a collector or upgrade the press to queue another load.
- **Make fewer trips.** Repair bridges, recover vehicles and link each biome to the central press by cableway or electric cart.
- **Keep what you earn.** Reinforce the fence, find Tuerca and defend the yard from above after dark.

**Scrapyard sim · 3D incremental · Night defense · Touch and keyboard**

Play the browser demo through Gherkin Games. Sign in to continue a saved game, or start fresh as a guest. The cover shows the [released north yard](https://github.com/AngelCarballlo/scrap-and-cash/commit/b001831e675a554eaf234dabc4f7459b6c03152a); the four gallery screenshots are from the [previous build](https://github.com/AngelCarballlo/scrap-and-cash/commit/33e67340a59ef96b4f0c656dc8d72fffcc9313e9).

<details>
<summary>Development</summary>

To prepare the cinematics locally, install FFmpeg with Theora and Vorbis and run `bash tools/prepare_cinematics.sh` before importing the project in Godot. The opening plays on a new game; the Central wakes separately when the first coin is credited.

Open `project.godot` in Godot 4.8 and press F5. Run the tests with `GODOT=/path/to/godot bash tools/test.sh`.

</details>
