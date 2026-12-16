# La señal · corte de revisión

Animación 2D original del primer cobro, **sin instalar en el juego**. La moneda S se queda en la bandeja. La luz cian de confirmación envía el aviso y la antena de la Central lo recibe. Solo después de que se abra el iris sale un pulso rojo que enciende los receptores de los robots de la mina y del pecio. Ninguno lleva panel solar.

Desde la raíz del repositorio, con Python 3, Pycairo, NumPy, SciPy y FFmpeg con libx264 y AAC:

```sh
/usr/bin/python3 tools/central_reel/render.py /tmp/scrappyard-review
```

En Debian los paquetes son `python3-cairo`, `python3-numpy`, `python3-scipy` y `ffmpeg`. Se puede añadir `--only horizontal` o `--only vertical` para renderizar una única cámara.

- `Central-Horizontal.mp4`: 1280 × 720.
- `Central-Vertical.mp4`: 720 × 1280. Cambia la puesta en escena, no es un recorte.
- Ambas versiones: 14,5 s, 348 fotogramas a 24 fps, sonido original estéreo a 48 kHz, sin locución.

El montaje y los tiempos están en `render.py`. La prensa (`press.py`), la Central (`central.py`) y las dos zonas (`places.py`, `outposts.py`) comparten el dibujo de `ink.py`. Los robots se articulan en `salvagers.py`. Los golpes y notas de `score.py` siguen el mismo reloj.

Usa una carpeta de salida **fuera del proyecto**. Los dos MP4 son para revisión; no son los Theora que reproduce Godot. No se toca la preparación de cinemáticas, el guardado, el disparador del primer cobro ni los másteres de la introducción y la moto.
