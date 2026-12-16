# Piloto: un desguace con dos frentes

Esta escena de pruebas no modifica el juego normal ni el guardado. La rama también contiene la ampliación definitiva: entra en el juego normal para probar sus recetas, desbloqueos y guardado. Usa el mapa, el almacén, los materiales y los modelos del juego, con un recinto de prueba mayor (36,4 × 15,4 m frente a 28,9 × 11,27 m en el original). Las defensas son un montaje de prueba, sin economía ni progresión definitivas.

1. Desde este directorio de proyecto: `godot --path . --script res://tools/perimeter_pilot/preview.gd`.
2. Repara el almacén. En Defensas puedes montar las tres piezas del piloto; en Robótica puedes montar un mini robot de muestra.
3. Pulsa **Probar oleada** para ver el ataque por el portón oeste y la rampa sur. Puedes tocar a los enemigos para ayudar. **Repetir oleada** permite volver a probarlo. Pulsa las flechas para caminar antes del combate. Los tres portones se abren al acercarte de día y cierran de noche; el lateral este queda vallado. Los caminos se integran en el mismo terreno que la carretera existente.

La torre abraza el muro, el mortero se instala fuera y la bobina se apoya en una zapata del muelle. Los talleres van pegados a la franja norte, con las entradas hacia una calle de servicio; la tienda y el almacén siguen siendo edificios distintos. El piloto mide cuántos enemigos llegan a las defensas, no cambia las reglas del combate de producción.

Pruebas: `godot --headless --path . --script res://tools/perimeter_pilot/preview.gd -- smoke` y `godot --headless --path . --script res://tools/perimeter_pilot/perimeter_pilot_wave_test.gd`.
