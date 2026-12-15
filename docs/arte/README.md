# SCRAPPYARD — Biblia visual y especificación de producción v1.0
Gherkin Games · Issue #12 · Nombre de trabajo acordado: **Scrappyard** (pendiente de confirmación comercial). Sustituye el nombre público Scrap & Cash en las propuestas; no renombrar automáticamente repositorio, package ID o rutas de guardado. Este documento prevalece sobre textos e imágenes de bocetos anteriores cuando exista contradicción. La revisión de C02 del 15 de diciembre fija el diseño del protagonista en el modelo del juego.

![Índice de las cinco referencias depuradas (vista previa)](00-indice.webp)

## Fuente de verdad y entrega
- La primera lámina del contrabandista es la referencia de su geometría, y la hoja 01 consolida el mismo aspecto y las expresiones. **Una silueta, un modelo, un rig y un material facial**, nunca variantes de personaje entre escenas.
- Las láminas de producción depuradas son: `01-personajes.jpg`, `02-armas.jpg`, `03-vehiculos.jpg`, `04-biomas.jpg`, `05-jefes-cofres-moneda.jpg`. El índice WebP de este repositorio es una vista previa comprimida de esas cinco hojas; la resolución original depurada se entrega aparte en `Scrappyard-referencias-Astra.zip`. Adjuntar ese paquete a la sesión de Work para modelar con detalle. No utilizar las hojas generales anteriores ni las variantes contradictorias.
- [Plano funcional de los cinco biomas](mapa-produccion.svg) y [ficha de iconografía y expresiones](identidad.svg) son diagramas técnicos, no renders de Godot. Las posiciones y dimensiones son propuestas de blockout, no balance definitivo.
- El arte generado es referencia conceptual. Work produce escenas y modelos 3D reales, materiales, rigs y animaciones. Codex programa lógica, colisiones funcionales, FSM, guardados y tests. Los cambios de mecánicas no se deducen de textos generados en las imágenes.
- Referencias de implementación: [#9](https://github.com/AngelCarballlo/scrap-and-cash/issues/9), [#10 programación](https://github.com/AngelCarballlo/scrap-and-cash/issues/10), [#11 aplicación artística en Godot](https://github.com/AngelCarballlo/scrap-and-cash/issues/11), [#12 dirección artística](https://github.com/AngelCarballlo/scrap-and-cash/issues/12), [PR #7](https://github.com/AngelCarballlo/scrap-and-cash/pull/7) y [PR #8](https://github.com/AngelCarballlo/scrap-and-cash/pull/8). No fusionar por tener arte bonito.

## 1. Identidad común
Cartoon industrial 3D de juguete mecánico: masas grandes, cantos biselados, placas de metal pintadas, desgaste localizado, siluetas legibles y materiales mates con reflejos controlados. Protagonista naranja y azul acero, visor cian; maquinaria y robots auxiliares en amarillo seguridad; contrabandista visor ámbar; enemigos luces rojas/ámbar y piezas más agresivas. El entorno no debe parecer una fábrica genérica hiperrealista ni una escena nocturna permanentemente oscura. Cámara cenital inclinada del juego, no cámara cinemática de los conceptos; comprobar todos los modelos desde ella.

| Uso | Color orientativo |
|---|---|
| Acero oscuro / UI | #182A38 / #304B5B |
| Amarillo maquinaria y selección | #FFC052 |
| Acero claro | #879CA4 |
| Visor aliado y plasma | #64E4E6 |
| Óxido localizado | #B86B46 |
| Alerta y enemigos | #E87557 |
| Energía alta | #82D4A1 |
| Visor mercader | #FFB32D |
| Moneda M01 | #F8C341 / #DA8418 |

**Marca**: SCRAPPYARD, SCRAPPY en acero claro, YARD amarillo cálido, placa industrial con pocos remaches. Usar mayúsculas solo en marca, no en textos de interfaz. Gherkin Games es estudio, no moneda ni nombre de zona. No rediseñar el logo del estudio a partir de las imágenes generadas.

## 2. Personajes — hoja 01
Escala orientativa en unidades Godot (1 unidad ~ 1 m); calibrar con el robot y las colisiones existentes. Alturas relativas: protagonista 1,30; mercader 2,00 incluido sombrero; Tuerca 0,70 hasta orejas; ayudante 0,50 sin carga. Estas relaciones tienen prioridad sobre la escala aparente de un recorte.
| ID | Diseño canónico | Piezas animables |
|---|---|---|
| C01 Contrabandista | Alto, cuerpo humanoide mecánico, sombrero de ala ancha amarillo gastado con banda azul acero y remaches; cuello alto de placas, gabardina larga de faldones azul acero, hombreras y botas amarillas, bandolera y cartera marrón, pantalla negra y dos ojos ámbar rectangulares. Sin pañuelo rojo, cigarro, sombrero de otra forma ni variante marrón. | Cabeza, brazos, manos, cadera, rodillas y faldones cortos articulados; textura/emisión facial separada. |
| C02 Protagonista | El robot de la versión jugable del **14/12/2026 a las 15:04 (hora peninsular)**. Casco naranja, visera azul oscuro con dos ojos cian verticales, antena asimétrica, mono azul, guantes y botas naranja cobrizo. Mochila modular con indicador de carga; imán rojo visible solo si se ha comprado. | Cuello, hombros, codos, manos, cadera, rodillas; mochila y luces; pivote de magnet; postura sentada en moto. |
| C03 Tuerca | Perro robot cuadrúpedo, cabeza compacta rectangular, hocico acero, orejas triangulares amarillas, visor cian, articulaciones circulares, cola mecánica corta. No antropomorfo ni mascota biológica. | Cuello, orejas, mandíbula opcional, cuatro patas segmentadas, cola. |
| C04 Ayudante | Recolector autónomo compacto de suelo, base baja con dos conjuntos de rodadura con neumáticos/orugas cortas según hoja 01, cuerpo acero, pantalla cian y caja amarilla superior abierta que muestra carga. No dron, no robot humanoide. | Rodadura, orientación, caja basculante y carga visible; expresión simple. |

### C01 — visor único, cuatro estados
Neutro: dos cuadrados ámbar. Duda: un signo ? centrado. Enfadado: dos ojos inclinados hacia el centro. Alegre: dos arcos hacia arriba. Mismo marco, color, forma de cabeza, sombrero, cuerpo y proporciones. Transición corta de emisión (0,15–0,25 s orientativo), no cambiar mesh. Animaciones: espera con balanceo mínimo, observar, saludar, mostrar maletín, reacción a interacción y embarcar/desembarcar. El mercader **solo** aparece en el puerto de Z01, tras repararlo y cada tres noches desde la reparación. Las reacciones son visuales; no inventar nuevas condiciones de compra.
### C02 — animación e interfaz integrada
**Referencia canónica:** [versión del 14/12, 15:04 CET](https://github.com/AngelCarballlo/scrap-and-cash/commit/42c3843e) y [ficha del rig](../WORKER.md). El modelo jugable prevalece sobre la lámina 01 para C02. No crear un conductor simplificado: a pie y en moto es el mismo rig; cambian la postura, el encuadre y la inclinación, no el casco ni las proporciones. Manos libres para el manillar y carga representada en la mochila.

| C02 a pie | El mismo C02 al conducir V01 |
|---|---|
| ![Robot naranja con ojos cian junto a la moto](c02-a-pie.webp) | ![Mochila, imán y batería del robot vistos desde la cámara de conducción](c02-en-moto.webp) |

Capturas del juego con mochila y botas mejoradas e imán equipado.

Indicador físico de energía sobre el casco (verde/ámbar/rojo según carga y batería instalada); dos tiras de carga en la mochila. Conservar el imán exterior y los refuerzos visibles de mochila y botas según el equipo real. El visor cian comunica expresión y no se usa como barra de energía. Sin cartel permanente para bajarse de la moto: tocar la moto o al conductor conserva la acción.

Idle, caminar, recoger, cargar, descargar, sentarse y conducir moto, dormir, reacción. Dinero siempre en esquina; sin joystick permanente. No copiar gabardina ni sombrero de C01.
### C03 / C04
Tuerca únicamente tras comprarlo, función de defensa existente; caminar/trotar, esperar, alertar, morder/atacar con rebote cartoon. Las ilustraciones que le atribuyen rastreo, carga o poderes nuevos no son requisitos. Ayudante únicamente tras contratarlo, circuito autónomo de recogida/venta existente: recoger, transportar, descargar, esperar. No conceder automáticamente gestión de obras o investigación.

## 3. Vehículos y armas — hojas 02 y 03
| ID | Modelo | Animación y comportamiento visual |
|---|---|---|
| V01 Moto inicial | Moto de desguace de dos ruedas gruesas, depósito naranja oxidado con emblema de engranaje, faro redondo ámbar, asiento marrón, chasis acero y suspensión visible, pequeño portaequipajes decorativo. Sin sidecar, sin coche, sin furgoneta. | Ruedas y suspensión, giro de manillar, inclinación en curva, apoyo al detenerse, polvo/salpicaduras; robot sentado y agarrando manillar. Transporte, no recolección automática. |
| V02 Pala | Amarillo industrial, cuatro ruedas grandes, cabina acero/azul, cuerpo articulado central, cucharón frontal gigante, dos hidráulicos visibles. | Girar articulación central, ruedas y suspensión, levantar y volcar, carga real representada con piezas instanciadas, barro y cabeceo. |
| V03 Embarcación de recuperación | Casco azul acero y óxido, cabina amarilla, grúa magnética funcional. Distinta de lancha P01 del mercader. | Flotación suave, estela, giro, cable y electroimán, izado y descarga. |
| V04 Excavadora | Orugas, cabina amarilla, pluma segmentada, pinza de demolición. | Rotación torreta y brazo/garra articulados, rodadura de orugas, agarre y desmontaje. |
| P01 Lancha mercader | Casco verde azulado oxidado, cabina compacta, lona naranja, neumáticos de defensa, cajas y faroles ámbar. | Llegar, amarrar, espera y salida; sin usarla como vehículo jugable. |

No hay coche/furgoneta conducibles en la nueva versión. Eliminar modelo interactivo, iconos y textos de compra/conducción del vehículo anterior. Restos de automóviles son chatarra estática permitida. Codex migra la compra/reparación existente a la moto sin pérdida de dinero ni progreso; si la partida estaba conduciendo, colocar al jugador y moto en un punto seguro y desocuparla. No simular una moto como vehículo omnidireccional: inclinación/agarre/velocidad propios, frenado y maniobra a baja velocidad mediante apoyo/paso atrás, sin marcha atrás motorizada ficticia.

| ID | Diseño único | Rig / FX |
|---|---|---|
| A01 | Cuchilla curvada de plasma cian, empuñadura negra, carcasa amarilla y acero, no sierra circular | Emisión de hoja, estela de tajo y lectura de alcance; icono de hoja curvada |
| A02 | Ametralladora industrial de cañones múltiples, carcasa amarilla/acero y tambor | Giro de cañones, fogonazo, retroceso, trazadoras, calor; icono del arma, no balas ni símbolo de alerta |
| A03 | Lanzamisiles compacto amarillo y acero, tubo ancho, cohete rojo visible | Lanzamiento, aviso de suelo, humo, explosión y recuperación; icono de cohete/lanzador reconocible |

Modelos de tienda y combate con misma silueta y materiales, iconos derivados de estos modelos. Niveles visuales por piezas reforzadas y emisión discreta, no sustituciones de diseño. Mantener la mecánica aprobada y no añadir aturdimiento al tajo ni alterar daño por textos de los bocetos. FX de muerte cartoon, sangre opcional; sin detalle anatómico realista.

## 4. Cinco biomas — hoja 04 y plano
**Z01 Desguace es la zona inicial**, no una entrada vacía, un pueblo ni una zona desbloqueable. Layout propuesto: norte hacia el interior (z negativo), sur costa, este derecha según cámara de referencia; coordinar rotación con implementación real. Cada zona tiene ruta principal continua, circuito de retorno y un atajo peatonal que no bloquea la progresión. Dimensiones de blockout orientativas y revisables tras probar cámara y radio de giro. No formar cinco franjas rectangulares idénticas; usar límites orgánicos de agua, roca, estructuras y pasillos.
| Zona | Extensión orientativa | Superficie/colores | Punto de interés | Acceso |
|---|---|---|---|---|
| Z01 Desguace | 48×38 m | hormigón cálido, tierra ocre, metal azul | patio de clasificación, taller, prensa, refugio, caja, puerto | inicial |
| Z02 Vertedero | 50×42 m | islas de barro, charcos turquesa-verde, tóxico lima | pala abandonada y gran acumulación de chatarra | puente construido |
| Z03 Central | 48×42 m | acero azul, losas grises, cian y señales amarillas | subestación, transformadores, cintas | compuerta reparada |
| Z04 Cementerio | 56×44 m | agua salina azul, cascos oxidados, plataformas arena | gran pecio, contenedores, barco de recuperación | pasarela reconstruida |
| Z05 Montaña | 56×46 m | roca arcilla, cobre, hierro, sombra violeta gris | terraza de coches prensados, excavadora y depósito | derrumbe despejado |

### Z01 — desguace vivo (base y economía)
- Centro: zona abierta de clasificación, rutas en lazo alrededor de la trituradora; dejar espacio de maniobra para futura pala y sus descargas.
- Oeste: taller/tienda y moto averiada, estanterías, neumáticos, pilas bajas y paso peatonal. Suroeste: refugio/cama y caja de dinero, protegidos por vallas; no colocar edificios bloqueando visión del robot.
- Este/fondo derecha: puerto del contrabandista en costa lateral, pequeño muelle dañado, cobertizo, faroles y amarre P01; visible desde inicio pero comerciante tras reparación. Norte: puente roto hacia Z02, agua y destino visible.
- Suelo cálido con juntas, manchas de aceite pequeñas, grava, vías, chatarra reconocible y montones estáticos. Luz solar cálida, postes, humo de máquina solo activa, tela y cables con movimiento ligero. Noche: mantener legibilidad de enemigos y perímetro; no ampliar la superficie de defensa sin ajustar simulación.
- Objetos mínimos: trituradora, tienda, refugio, caja, moto, vallas, bobina, grúa decorativa, contenedores, barriles, neumáticos, puente y puerto. Cofre de servomotor en ruta lateral, componente obligatorio legible sin revelar mapa completo.

### Z02 — vertedero inundado (primera expansión)
- Entrada sur por puente ancho para V02. Isla central elevada de tierra firme, carril firme perimetral en lazo, charcas y canales orgánicos a ambos lados, atajos peatonales sobre tablones con retorno.
- Pala V02 averiada visible al fondo desde el puente; patio firme de reparación y giro. Chatarra semihundida y llantas en depósitos próximos al recorrido frontal; área amplia para llenar cucharón. Retorno directo a trituradora inicial.
- Barro marrón verde oscuro: ralentización visible por surcos y salpicadura; tóxico lima con burbujas, señales y contorno, no confundir agua normal con zona peligrosa. No bloquear retorno o crear caída irreversible.
- Restos oxidados, postes, troncos secos, lonas, tuberías rotas y juncos sencillos. Niebla baja limitada, burbujas, insectos ambientales, goteo y agua. Cofre tecnológico en islote por paso a pie; sin obligar a cruzar peligro.
- Salida norte por acceso eléctrico cerrado. La obra puente: mostrar pilares rotos → soportes metálicos colocados por grúa/robots → tablero por segmentos → soldadura y polvo → barandas y colisión activa.

### Z03 — central eléctrica (automatización)
- Recinto de losas industriales, corredor principal en U alrededor de subestación central, plataforma lateral de transformadores y cintas de clasificación; conexiones claras con Z02/Z04.
- Entrada por compuerta oxidada: caja de control sin energía, restauración con dinero, luces por secuencia, motor con vapor y compuerta sube; estado final persistente.
- Dos torres de refrigeración como silueta de fondo sin tapar cámara, tuberías y aisladores, ventiladores giratorios, generador con zumbido. Cintas y poleas animadas según estado real, piezas moviéndose al procesar.
- Descargas anunciadas por balizas y arcos cian antes de activar; vapor delimitado. Ruta segura alternativa, sin peligro invisible. Cofre industrial en sala secundaria con herramienta requerida; chatarra técnica y componentes de alto valor.
- Paleta azul acero y gris frío, señales amarillo y cian eléctrico; no repetir barro verde ni iluminación tropical.

### Z04 — cementerio de barcos (exploración marítima)
- Entrada por pasarela de acero rota: grúa coloca segmentos, suelda, termina barandas y acceso. Costa dentada con plataforma transitable, gran casco varado de fondo, embarcadero jugable, islotes separados por canales.
- Barco V03 recuperable y grúa magnética, amarre con área clara de carga/descarga. Chatarra sumergida identificada por siluetas y burbujas en puntos fijos; rutas de navegación visibles. No confundir este puerto con P01 de Z01.
- Corrientes avisadas por líneas de espuma y boyas, oleaje animado controlado y zonas de navegación seguras. Redes, anclas, contenedores, cuerdas, neumáticos, vigas y cascos rojizos. Gaviotas lejanas y viento, espuma en bordes.
- Restos navales y piezas pesadas; cofre oculto en islote accesible mediante V03. Salida de tierra al acceso de montaña. Luz salina y contraluz cálido; agua azul profunda, óxido naranja, arena gris.

### Z05 — montaña de hierro (maquinaria pesada)
- Entrada por derrumbe bloqueado con excavadora de obra/maquinaria: piedras y chatarra se retiran por fases, polvo breve, ruta definitiva abierta; nada de explosivos realistas explicados.
- Terrazas de roca, circuito ancho de maquinaria y rampas transitables, ladera alta como fondo, cintas elevadas y taludes, gran depósito de metal y patio de desmontaje de vehículos estáticos. Excavadora V04 averiada en plataforma firme.
- Desprendimientos telegrafiados con vibración, polvo y pequeñas piedras antes del evento; ruta de retorno alternativa. Evitar caída sin salida. Pinza debe desmontar piezas visibles, no borrar depósito sin animación.
- Paleta hierro, arcilla y cobre con sombras violeta gris. Polvo en viento, grúas y rodillos de fondo, pilas de metal prensado, maquinaria grande. Cofre raro en ruta lateral, planos/tecnología exclusiva. Los tres jefes siguen en guardia nocturna; no introducir jefe final de bioma por una imagen.

## 5. Enemigos, cofres y moneda — hoja 05
- Ladrones actuales: pequeños en ropa blindada oscura y máscara/visor hostil; corredor ligero, bruto ancho, veloz con propulsión, saboteador con herramienta, escudo frontal. Siluetas distintas y equipo visible desde cámara. No convertir al perro aliado en enemigo.
- Demoledor: enorme, hombros cuadrados, martillo de chatarra visible, pose de preparación y golpe al suelo; luces cálidas. Araña: cuerpo bajo, patas mecánicas articuladas, visor/núcleo rojo, salto y descarga anunciada. Rey: cuerpo de placas pesadas, corona de metal, escudo grande reconocible, núcleo rojo, fases y refuerzos. Usar una única malla por jefe con partes móviles; no inventar habilidades ni moverlos a biomas.
- Cofre básico acero y cierre ámbar; industrial con refuerzo azul y cerrojo de herramienta; tecnológico violeta/cian con módulo; raro dorado con blindaje y cierre único. Cada uno tiene tapa con bisagra, luz de estado, interior y recompensa física. Abierto queda abierto y apagado. Colores complementan forma, nunca son el único indicador. Sin cajas de pago.
- **M01 moneda:** disco dorado grueso con borde dentado tipo engranaje, centro naranja-dorado, letra S elevada en oro claro, contorno oscuro. Única moneda en HUD, tienda, recompensas y partícula de cobro. No dólar, billetes verdes, engranaje vacío ni múltiples divisas. Mantener importes y economía actuales; cambiar solo representación, no multiplicar saldos. SVG técnico en identidad.svg.

## 6. UI y animaciones
Día: dinero + M01 siempre, energía física del casco y carga física de mochila. Resaltar objetos interactivos cercanos, no iconos de interacción flotando. Noche: indicador luna–amanecer con progreso real de oleadas, barra de energía inferior, tres slots con los iconos A01/A02/A03 y estado, barra de jefe solo cuando corresponda. Sin barra de vida genérica, minimapa permanente, teclas PC ni combos. Pausa: pantalla completa con fondo de partida oscurecido, jerarquía clara, texto legible y carta de robot. La tienda muestra modelos de armas y precio con M01, sin precios inventados por imágenes.
Animaciones de obra y llegada saltable; estados de reposo y movimiento condicionados por lógica, efectos ambientales agrupados por zona y presupuesto móvil. FX no ocultan peligro ni texto. Respetar sonido, reducción de movimiento, desactivar sangre. Cada textura, malla y animación tiene ID estable, materiales compartidos y origen/pivotes documentados. Exportar GLB con escala consistente y nodos de anclaje; usar colisiones simplificadas, no malla render como física por defecto.

## 7. Auditoría de las imágenes y decisiones
Se conservaron únicamente recortes de las hojas generadas, separados por familia. **Descartado**: contrabandista marrón/pañuelo rojo alternativo, protagonista con sombrero y gabardina del mercader, ayudante flotante, Tuerca con funciones nuevas, armas como sierras, coches y furgonetas jugables, icono moneda sin S, precios, barras de vida/teclas/minimapas y textos de mecánicas inventadas. Las vistas de ambiente son referencias de formas/color; coches de fondo son solo chatarra estática. Los recortes de arma/vehículo son conceptos, no vistas ortográficas exactas: modelar según especificación y comprobar silueta desde juego. No se afirma que la perspectiva, geometría o proporción generada sea una medición exacta. La aprobación final de modelado, tamaño de mapa, FPS, economía y nombre comercial sigue pendiente de ejecución/prueba.

## 8. Handoff: orden y verificación
1. Work lee esta biblia, el índice y el paquete de cinco láminas. Blockout de Z01/Z02 con puente, moto, pala, personaje y props; compara en cámara real. Producir modelos/escenas/animaciones, luego resto de biomas, mercader, armas, jefes, cofres, UI, audio y FX.
2. Codex implementa contratos de nodos, movimiento, colisiones, interacción, guardado, migraciones, economía y FSM; arregla regresión previa de grúa. No rehacer el arte de Work.
3. Integración por fases: Work produce assets con IDs y pivotes; Codex conecta eventos y estados; Work compara capturas de Godot con estas hojas; corregir desvíos y repetir. No modificar main sin validación. Renders reales 390×844 y otra relación de pantalla, secuencias de giro/carga/descarga, obra antes/durante/después, expresiones C01, cinco zonas, jefes, tienda y HUD. Medir rendimiento sin inventar resultados. README final con capturas reales, no estas referencias.

**Aceptación #12:** propuesta visual canónica y auditada entregada; pendiente de aprobación explícita de los recortes finales y de modelado en #11. No cerrar #12 como si ya existiera arte final dentro de Godot.
