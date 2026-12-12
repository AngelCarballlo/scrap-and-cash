# Scrap & Cash · Pedido del taller

**Decisión:** tras comprar las primeras botas, el almacén publica un único pedido opcional: dos cables y un tubo a cambio de $75. Se pueden vender por separado en la prensa por su valor normal o reservarlos para el pedido. La entrega usa primero las piezas guardadas y luego las del saco; no marcha con piezas insuficientes. El Taller y el tutorial conservan sus requisitos. Tras completar el pedido, el almacén vuelve a su rutina normal.

**Progresión:** el pedido aparece tras las primeras botas, sin reactivar el catálogo de misiones antiguo ni crear un menú nuevo. Una tarjeta discreta en Almacén muestra qué queda, paga y confirma la entrega; al salir de la tienda, un solo aviso corto señala que hay un pedido en el almacén. El jugador puede seguir vendiendo e ignorarlo. Conserva el marcador espacial habitual de las otras acciones.

1. Probar primero el contrato como regla (tests/workshop_order.gd); confirmar rojo. Añadir a yard.gd comprobación de botas/turno/posición, existencias y cobro único a través de la caja real, con entrega explícita al pulsar. Restar exactamente las piezas elegidas, preservando las demás. Añadir un booleano de estado opcional validado a snapshot/restore; un archivo antiguo funciona como antes y el pedido está disponible si ya se compraron las botas.
2. Añadir la tarjeta a Almacén con los controles y medidas existentes. Reusar las miniaturas que ya se usan en las obras, indicar caja pendiente según el sistema de cobro real y no hacer la entrega con un toque en el título. La misma pantalla debe seguir permitiendo guardar y retirar.
3. Probar el circuito con input en la escena: recoger, vender, comprar botas, reservar frente a vender, depositar/entregar, comprobar que no se paga dos veces y que persiste. Medir a 390×844, tamaño corto y horizontal; una pasada automatizada no reemplaza iPhone real. Ajustar si distrae de la ruta o si hay demasiadas pantallas.
4. Si el circuito merece conservarse, preparar y arrancar PCK candidato con las verificaciones. No publicar desde esta rama experimental, ni mezclarla con builds públicas o repositorios ajenos.

Reanudación: rama local night/workshop-pilot, base local 7e4e7dd. La prueba roja se preparó a las 01:38; la primera ronda larga de las 02:00 continúa en el paso 1.
