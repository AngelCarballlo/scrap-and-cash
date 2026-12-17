<h1 align="center">Scrappyard</h1>
<p align="center"><strong>Salvage. Rebuild. Survive.</strong></p>
<p align="center">A 3D incremental game about exploration, scrap management and night defense by Gherkin Games.</p>
<p align="center">
  <a href="https://gherkin-games.cream-raven-3881.chatgpt.site/play/scrap-and-cash/"><strong>▶ Play in your browser</strong></a>
  · <a href="README.md">Español</a>
</p>

![The robot in front of the ruined Foundry, Dynamo and Robotics Workshop](docs/ruinas/01-inicio-talleres.webp)

You are a robot trying to make a living on an abandoned industrial island. Scavenge parts and turn them into cash at **The Jaw**. Rebuild facilities, recover vehicles and open new routes. After dark, protect your safe from raiders who want to steal your earnings.

## Your island, your decisions

<table>
  <tr>
    <td width="50%" align="center" valign="top"><img src="docs/preview/45-talleres.webp" alt="Rebuilt Foundry and Robotics Workshop by day and night"><br><strong>Rebuild your yard</strong><br>Restore the warehouse, manufacture defenses and assemble collector robots.</td>
    <td width="50%" align="center" valign="top"><img src="docs/preview/store/03-pala.webp" alt="Wheel loader collecting scrap in the flooded dump"><br><strong>Recover machinery</strong><br>Repair the motorcycle, wheel loader and other vehicles to explore and carry more.</td>
  </tr>
  <tr>
    <td width="50%" align="center" valign="top"><img src="docs/preview/structure-muelle.webp" alt="Boat beside the dock of an offshore island"><br><strong>Explore beyond the coast</strong><br>Discover islands, docks, wrecks and caches.</td>
    <td width="50%" align="center" valign="top"><img src="docs/preview/store/05-noche.webp" alt="Night combat against a boss near the perimeter"><br><strong>Defend your earnings</strong><br>Survive raids and bosses until dawn.</td>
  </tr>
</table>

## By day: build your business

- Collect scrap on foot, upgrade your backpack, tools, boots and magnet, and manage the robot's battery.
- Restore ruined facilities and expand the perimeter. Store parts for crafting, install Dynamo rotors to recover energy while processing scrap, and assign jobs to collector robots.
- Recover vehicles, repair bridges and link biome hoppers to The Jaw with cableways and freight carts. Repairing a station unlocks free subsequent shipments.
- Explore facilities such as the pumping station, operate their mechanisms and discover caches with permanent upgrades.

## By night: protect the safe

Defend the first night manually. As the yard grows, reinforce its fence, acquire Tuerca and manufacture automated defenses at the Foundry. A smuggler visits the harbor with weapons and upgrades for the raids. Combine defenses with direct attacks against waves, saboteurs and bosses.

## A world to discover

**Scrapyard · Flooded Dump · Power Station · Ship Graveyard · Iron Mountain**

Five main regions and an offshore archipelago, with distinct materials, landscapes and facilities.

<p align="center"><img src="docs/preview/11-isla.webp" alt="Aerial view of the five main island regions" width="720"></p>
<p align="center"><sub>Development overview of the main island; does not show the full later maritime expansion.</sub></p>

<details>
<summary>More screenshots and animations</summary>

<p align="center"><img src="docs/preview/darsena.gif" alt="Animated dock sequence" width="560"></p>

[Ruined facilities](docs/ruinas/01-inicio-talleres.webp) · [Rebuilt workshops](docs/preview/45-vertical.webp) · [Dynamo in action](docs/preview/dynamo/recarga.webp) · [Power Station bridge](docs/preview/47-puente.webp)

</details>

**3D incremental · Exploration · Management · Night defense · Touch and keyboard**

The browser demo is available through Gherkin Games. The game is in development; screenshots come from several real Godot builds. This documentation describes mechanics integrated into `test`, not pending proposals.

<details>
<summary>Local development</summary>

Requirements: Godot 4.8 (Compatibility renderer) and FFmpeg with Theora and Vorbis to prepare cinematics.

```bash
bash tools/prepare_cinematics.sh
```

Open `project.godot` in Godot and press F5. To run the test suite:

```bash
GODOT=/path/to/godot bash tools/test.sh
```

`main` is the primary branch; `test` is the integration branch. The publishing workflow produces a web export identified by its source commit.

[Night combat](docs/night-combat/README.md) · [Player robot](docs/WORKER.md) · [Model credits](assets/perimeter/CREDITS.md) · [Space Grotesk license](assets/fonts/OFL.txt)

</details>
