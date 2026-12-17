<h1 align="center">Scrappyard</h1>
<p align="center"><strong>Recoge. Reconstruye. Resiste.</strong></p>
<p align="center">Un juego incremental 3D de exploración, gestión de chatarra y defensa nocturna, de Gherkin Games.</p>
<p align="center">
  <a href="https://gherkin-games.cream-raven-3881.chatgpt.site/play/scrap-and-cash/"><strong>▶ Jugar en el navegador</strong></a>
  · <a href="README.en.md">English</a>
</p>

![El robot frente a la Fundición, el Dínamo y el Taller de Robótica en ruinas](docs/ruinas/01-inicio-talleres.webp)

Eres un robot que intenta ganarse la vida en una isla industrial abandonada. Recorre el desguace, recoge piezas y conviértelas en dinero en **La Mandíbula**. Reconstruye edificios, recupera vehículos y abre nuevas rutas. Cuando anochezca, protege la caja fuerte de quienes quieren llevarse tu recaudación.

## Tu isla, tus decisiones

<table>
  <tr>
    <td width="50%" align="center" valign="top"><img src="docs/preview/45-talleres.webp" alt="Fundición y Taller de Robótica reconstruidos de día y de noche"><br><strong>Reconstruye el desguace</strong><br>Restaura el almacén, fabrica defensas y monta robots recolectores.</td>
    <td width="50%" align="center" valign="top"><img src="docs/preview/store/03-pala.webp" alt="Pala cargadora recogiendo chatarra en el vertedero"><br><strong>Recupera maquinaria</strong><br>Repara la moto, la pala cargadora y otros vehículos para explorar y transportar más.</td>
  </tr>
  <tr>
    <td width="50%" align="center" valign="top"><img src="docs/preview/structure-muelle.webp" alt="Embarcación junto al muelle de una isla secundaria"><br><strong>Explora más allá de la costa</strong><br>Descubre islas, embarcaderos, pecios y alijos.</td>
    <td width="50%" align="center" valign="top"><img src="docs/preview/store/05-noche.webp" alt="Combate nocturno contra un jefe junto al perímetro"><br><strong>Defiende lo que has ganado</strong><br>Sobrevive a las incursiones y a los jefes hasta el amanecer.</td>
  </tr>
</table>

## De día: construye tu negocio

- Recoge chatarra a pie, mejora tu mochila, herramientas, botas e imán y administra la batería del robot.
- Repara edificios en ruinas y amplía el perímetro. Guarda piezas para fabricar mejoras, instala rotores en el Dínamo para recuperar energía al procesar chatarra y asigna trabajos a tus robots recolectores.
- Recupera vehículos, repara puentes y conecta las tolvas de otros biomas a La Mandíbula mediante teleféricos y carros de transporte. La reparación es el coste de acceso; los envíos posteriores no tienen tarifa.
- Explora instalaciones como la estación de bombeo, resuelve sus mecanismos y busca cofres con mejoras permanentes.

## De noche: protege la caja

La primera guardia se defiende manualmente. A medida que crece el patio, puedes reforzar la valla, conseguir a Tuerca y fabricar defensas automáticas en la Fundición. El contrabandista visita el puerto y ofrece armas y mejoras para las incursiones. Combina tus defensas con ataques directos para hacer frente a oleadas, saboteadores y jefes.

## Un mundo por descubrir

**Desguace · Vertedero inundado · Central eléctrica · Cementerio de barcos · Montaña de hierro**

Cinco regiones principales y un archipiélago con rutas marítimas. Cada zona tiene sus propios materiales, paisajes e instalaciones.

<p align="center"><img src="docs/preview/11-isla.webp" alt="Vista aérea de las cinco regiones principales de la isla" width="720"></p>
<p align="center"><sub>Vista general de la isla principal durante su desarrollo; no incluye toda la expansión marítima posterior.</sub></p>

<details>
<summary>Más imágenes y animaciones</summary>

<p align="center"><img src="docs/preview/darsena.gif" alt="Secuencia animada de la dársena" width="560"></p>

[Edificios en ruinas](docs/ruinas/01-inicio-talleres.webp) · [Talleres reconstruidos](docs/preview/45-vertical.webp) · [Dínamo en funcionamiento](docs/preview/dynamo/recarga.webp) · [Puente de la Central](docs/preview/47-puente.webp)

</details>

**Incremental 3D · Exploración · Gestión · Defensa nocturna · Táctil y teclado**

La demo web está disponible en Gherkin Games. El juego sigue en desarrollo; las capturas proceden de diferentes entregas reales de Godot. La documentación describe las mecánicas integradas en `test`, no las propuestas todavía pendientes.

<details>
<summary>Desarrollo local</summary>

Requisitos: Godot 4.8 (renderizador Compatibility) y FFmpeg con Theora y Vorbis para preparar las cinemáticas.

```bash
bash tools/prepare_cinematics.sh
```

Abre `project.godot` con Godot y pulsa F5. Para ejecutar la batería de pruebas:

```bash
GODOT=/ruta/a/godot bash tools/test.sh
```

`main` es la rama principal; `test` contiene la versión de integración. El workflow de publicación genera una exportación web identificada por el commit de origen.

[Defensa nocturna](docs/night-combat/README.md) · [Robot protagonista](docs/WORKER.md) · [Créditos de modelos](assets/perimeter/CREDITS.md) · [Licencia de Space Grotesk](assets/fonts/OFL.txt)

</details>
