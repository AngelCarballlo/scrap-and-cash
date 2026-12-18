# Reproducción en Godot 4.8

* [Contrabandista en vertical](vertical.mp4) a 6 fps con sonido. [Captura anterior](before-cropped.mp4) a 3 fps. En esta última el proyecto abrió el grabador en vertical y la prueba cambió después el encuadre a horizontal, por lo que quedó recortada.
* [Mezclas completas](film-audio.zip) del bus Master en las 23 secuencias y seis muestras anteriores. [Mediciones](levels.csv) sobre PCM. Sin escucha física.
* [Registro final](playback-final.log) y [telemetría](playback-final.csv) en 8bcd942. La prueba recorre el reloj de las escenas a 24 pasos por segundo en modo headless, con final natural y con Escape. Comprueba pausa, control de cámara, vuelta del reloj y entrada táctil en juego o combate. La prueba prepara el estado del juego y no recorre la campaña completa. La cadencia simulada no mide rendimiento.
* [Separación del muelle](merchant-clearance.log) y [regresión de entradas](merchant-input-comparison.log). Las entradas son eventos inyectados en Godot.
* playback-before corresponde a 80bd5b4. Una ejecución posterior terminó con señal 11 del motor ([traza](first-run-crash.log)). La repetición en e77e7b0 (playback-after) y la ejecución final con pausa y foco solapados (playback-final) terminaron sin reproducir el cierre.

Para repetir desde la raíz con Godot 4.8 estable

```sh
godot --headless --import
godot --headless --fixed-fps 24 -s tests/cinema_playback.gd -- /tmp/playback.csv
godot --headless -s tests/merchant_clearance.gd
godot --headless --fixed-fps 60 -s tests/merchant_cinema_input.gd -- wide
godot --headless -s tests/cinema_audio.gd
godot --headless --max-fps 18 -s tests/engine_cinema.gd -- audio /tmp/reel
godot --fixed-fps 6 --write-movie /tmp/merchant.avi -s tests/engine_cinema.gd -- movie merchant
```
