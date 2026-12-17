# #57 — Auditoría de exteriores: inventario estático y evidencia pendiente

Base: test 3284989f3a4cfb319caa85a5af4209bbc22b1326 (PR #54 ya integrada). No se toca main, economía, minijuegos, estados de desbloqueo ni guardados. La revisión de fuentes no sustituye una inspección visual real.

| Región | Activo / posición (x,z) | Evidencia y decisión provisional | Prioridad |
|---|---|---|---|
| Desguace | La Mandíbula, patio y fachada | world.gd, production_press.gd: muelles y bahías diferenciados; conservar hasta inspección de cámara | Media |
| Desguace | Fundición / Robótica | civic_workshops.gd: cubiertas plegadas, crisol, útiles y partes animadas; conservar | Baja |
| Desguace | Neumáticos (12,5.8), señales, mobiliario | island_view.gd: cuatro cilindros; revisar lectura de la pila | Media |
| Vertedero | Estación (-63,1.3), emisario | pump_wharf.gd: tubería rota hueca, soportes, válvula, chorro continuo y salpicadura; preservar #52 | Baja |
| Vertedero | Cribado (-55.5,-8), banco (-35.6,-8) | rake_screen.gd y workyard_art.gd: barras, guía y canalización; mantener posiciones | Baja |
| Central | Torres sur (40.2,1) y (51.8,1) | Sustituidas por wind_turbine.gd: base de 3.2×3.2, mástil cónico, buje, góndola, escalera, armario y tres palas cerradas con torsión; dos LOD; giro en Z y guiñada en Y | Alta |
| Central | Enfriadores norte (40.2,-17) y (51.8,-17) | axial_cooler.gd: aletas, cobre, rejilla y siete palas, conservar | Baja |
| Central | Subestación (63.5,-3.1), Tesla, alimentador (55,-1), carrete (54,-8), batería (36,3) | tesla_station.gd, grid_spares.gd, district_effects.gd: descargas, aisladores, carrete con radios, conductos; preservar #52 | Baja |
| Cementerio | Pecios (-38,-41.8) y (-18,-41.8) | Sustituidos por coastal_workboat.gd: casco de nueve estaciones, tres tracas de color, proa estrecha, puente acristalado, escotillas y cabrestante, barandilla rota; pivotes y rectángulos originales | Alta |
| Cementerio | Freighter y sloop offshore | shipwreck.gd, drowned_sloop.gd: buque modelado, costillas, fractura y oleaje existente; no duplicar | Baja |
| Cementerio | Loft (-31,-47), muelles y grúas | industrial_rows.gd: tejado a dos aguas y torno; harbor_slip.gd: apoyos que siguen el banco y rampas; revisar amarre desde barco | Media |
| Montaña | Molino (30,-50.1), alimentación (37,-51) | ore_mill.gd: fundición, tolva, pórtico, pasarela y escalera; conservar | Baja |
| Montaña | Riscos, taludes y margen | island_view.gd: nueve lados × cinco anillos irregulares, faldones unidos y color por altura; landscape.gd: vegetación y roca en lote | Baja |
| Archipiélago | Molino de sal (-39.4,-77.65), meteorológica (-12.3,-73.25), faro (62.3,30.6) | salt_windmill.gd, weather_hut.gd, watch_light.gd: velas curvas, veleta, linterna giratoria; conservar | Baja |
| Archipiélago | Vapor (-45,29.3), acequia (-20.5,29.3) | steam_bank.gd, reed_mill.gd: caldera, retorno y rueda sobre canal con spray; conservar | Baja |
| Global | Caminos, puentes, tolva, vehículos, mobiliario | island_view.gd, world.gd, harbor_slip.gd: rutas y superficie compartida, construcción y cámaras, descarga y entrada; falta comprobar las rutas a pie/moto/pala/barco | Alta |

## Presupuesto geométrico y render

Cada aerogenerador tiene una superficie estática, una góndola, una superficie de rotor visible (LOD cercano o lejano) y una de detalles solo de cerca. El rotor cercano utiliza 8 secciones longitudinales de cuerpo y 8 lados, más dos secciones de punta; el lejano 3 y 6 más dos de punta. Las dos representaciones nunca deben dibujarse juntas. Cada pecio consta de una superficie opaca horneada, en lugar de múltiples objetos separados. Estas son propiedades estructurales, no mediciones reales de draw calls ni FPS.

## Validación reproducible

- La suite tests/industrial_rows.gd comprueba ambos molinos, los dos enfriadores, huellas originales, jerarquía rotor/guiñada, diferencia de LOD, movimiento reducido, fluidez, distancia, ambos pecios y las regresiones de Tesla y emisario ya presentes. Debe ejecutarse en Godot 4.8.
- tools/exterior_art_views.gd genera planos de juego y detalle en vertical y horizontal, contadores de render por plano y 24 cuadros del giro en cada orientación. Utilizar el mismo script en la revisión base y candidata, con el mismo renderer, hardware, semilla y resolución.
- Ejecución: preparar cinemáticas, importar proyecto; ejecutar godot --headless --path . --script res://tests/industrial_rows.gd. Para evidencia visual usar un display GL y godot --fixed-fps 60 -s tools/exterior_art_views.gd -- /tmp/exteriors. Repetir en la base copiando solo el script de captura. Comparar PNG y métricas; crear GIF a partir de las secuencias rotor.
- Pendiente: ejecutar pruebas, generar y revisar capturas, comparar métricas reales, revisar oclusión desde cámara normal, probar navegación y web, y decidir los restantes cambios de arte. No se afirma que la auditoría esté completa ni que se hayan medido 60 FPS.
