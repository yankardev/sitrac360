# Un viaje de Pacasmayo a Trujillo

[Inicio](../README.md) · [Instalación](../docs/guia/INSTALACION.md) · [Arquitectura](../docs/guia/ARQUITECTURA.md) · [Probar con Postman](#probar-la-api-con-postman)

El pedido **PED-0004** requiere llevar **35 toneladas de cal a granel**. Vas a reservar un conductor y dos unidades, autorizar **75 galones** y cerrar el viaje tras recorrer **110 km**. Los valores pertenecen a esta demostración.

> [!NOTE]
> El ejemplo usa conductores ficticios de una instalación nueva con datos de prueba. Tanto la web como Postman modifican el pedido. Elige una de las dos rutas por instalación. Si el pedido 4 ya está asignado o finalizado, [crea un entorno independiente](../docs/guia/INSTALACION.md#solucionar-problemas) para repetir la prueba sin perder tus datos.

## Entrar al sistema

Abre [localhost:4200](http://localhost:4200) tras [iniciar Docker](../docs/guia/INSTALACION.md). Usa la cuenta de administración para recorrer todas las pantallas en una sesión. Para simular el trabajo de dos áreas, alterna entre Operaciones y Combustible.

| Rol de demostración | Usuario | Clave de ejemplo | Pantallas de interés |
| --- | --- | --- | --- |
| Administración | `admin.sitrac` | `Admin123*` | Todas, incluida Seguridad |
| Operaciones | `operador.sitrac` | `Operador123*` | Pedidos, conductores, flota, programación y viajes |
| Combustible | `combustible.sitrac` | `Combustible123*` | Solicitudes y autorizaciones |
| Supervisión | `supervisor.sitrac` | `Supervisor123*` | Operaciones y combustible |

Mantén desactivado el correo real. En esta práctica, `SIMULADA` es el resultado esperado de una notificación.

## 1. Asignar el pedido

En **Pedidos**, comprueba que `PED-0004` figure como `REGISTRADO`. En **Programación**, elige **Nueva programación** y completa la asignación.

| Campo | Valor para esta prueba |
| --- | --- |
| Pedido | `PED-0004`, Pacasmayo a Trujillo, 35 t |
| Conductor | Juan Carlos Ramírez Torres, conductor 1 de los datos de prueba |
| Tracto | `T1A-201`, Volvo FH 540, 35 t |
| Semirremolque | `S1A-301`, bombona de 35 t |
| Fecha y hora | Elige un día futuro a las 08:00 |

Pulsa **Crear programación** y anota su código. El pedido pasa a `PROGRAMADO` y el sistema reserva el conductor y las unidades. El conductor 2 ya tiene una programación activa, por eso no aparece entre los disponibles.

![Lista de programaciones con el pedido 4 y sus recursos asignados](../docs/capturas/programacion.png)

> **Hora de programación.** El [listado de Programación](../sitrac-frontend/src/app/pages/programacion/programacion.html) usa UTC. En las capturas, las 08:00 de Lima se muestran como 13:00 en esa tabla. El panel usa la hora local del navegador. Identifica la operación por su código.

## 2. Autorizar combustible

En **Combustible**, busca la [solicitud pendiente](../docs/capturas/combustible.png) que coincide con el código de programación. Si todavía no aparece, espera unos segundos y actualiza la lista. RabbitMQ comunica la nueva asignación a este módulo.

1. Pulsa **Atender solicitud**.
2. Selecciona **Base Pacasmayo - Tanque 01** y escribe `75` en el campo de galones.
3. Pulsa **Confirmar y generar notificación**.
4. Comprueba la solicitud confirmada y el aviso simulado al conductor en **Notificaciones**.

![Autorización de 75 galones en la base de Pacasmayo](../docs/capturas/autorizacion.png)

Los 75 galones son la **cantidad autorizada**. El consumo real del vehículo requeriría mediciones adicionales.

## 3. Registrar la salida

En **Viajes**, pulsa **Generar viaje**, selecciona la programación del pedido 4 y confirma. Localiza el viaje nuevo en estado `PROGRAMADO`. Pulsa **Iniciar**, elige el mismo día a las **08:20** e ingresa `125610` como kilometraje de salida. Pulsa **Confirmar salida**.

![Viaje de Pacasmayo a Trujillo en curso y kilometraje de salida](../docs/capturas/viajes.png)

## 4. Cerrar el viaje y verificar el resultado

Pulsa **Finalizar**. Registra la llegada a las **12:30** del mismo día con `125720` km y pulsa **Finalizar viaje**. La diferencia entre las lecturas es de **110 km**.

![Viaje finalizado con ambas lecturas del odómetro](../docs/capturas/cierre.png)

| Pantalla | Resultado esperado |
| --- | --- |
| Viajes y Pedidos | Ambos registros en `FINALIZADO` |
| Programación | Asignación `FINALIZADA` |
| Conductores y Flota | Conductor, tracto y semirremolque disponibles de nuevo |
| Notificaciones | Notificación de cierre en estado `SIMULADA` con la constancia PDF como adjunto |

[Ver una constancia de ejemplo en PDF](../docs/guia/constancia-prueba-ficticia.pdf). Esta muestra corresponde al viaje ficticio 9001 que usa la prueba de Java.

## Probar la API con Postman

Usa una copia nueva de los datos de demostración. Este recorrido registra operaciones en la base local y deja el pedido indicado en estado `FINALIZADO` al terminar.

1. Importa [SITRAC_FINAL.postman_collection.json](../docs/postman/SITRAC_FINAL.postman_collection.json) en Postman.
2. Selecciona **No Environment** para evitar que otras variables reemplacen las de la colección. Comprueba que `baseUrl` sea `http://localhost:8088` y `pedidoId` sea `4`.
3. Ejecuta la colección completa en el **Collection Runner** con una iteración, en el orden indicado. La colección calcula una fecha futura, guarda los identificadores generados y vuelve a consultar la solicitud si RabbitMQ aún está procesando el evento.
4. Comprueba los resultados. La respuesta `409` de **Rechazar conductor ya asignado** es intencional. La siguiente petición usa el conductor 1 y debe responder `201 Created`.

| Operación | Resultado que interesa |
| --- | --- |
| `POST /api/programaciones` con conductor 2 | `409` por programación activa |
| `POST /api/programaciones` con conductor 1 | `201` y un nuevo `id` |
| `GET /api/combustible/solicitudes` | Solicitud `PENDIENTE` con el mismo `programacionId` |
| `PUT /api/combustible/solicitudes/{id}/confirmar` | Solicitud `CONFIRMADA` |
| `POST /api/viajes` y dos llamadas `PUT /api/viajes/{id}` | `PROGRAMADO`, `EN_VIAJE` y `FINALIZADO` |
| `GET /api/notificaciones` | Historial de avisos al conductor y al cliente |

Si una llamada falla después de crear la programación, consulta primero los registros existentes. Repetir la creación puede provocar otro conflicto de asignación.

[Ver cómo se coordinan los servicios](../docs/guia/ARQUITECTURA.md) · [Volver al proyecto](../README.md)
