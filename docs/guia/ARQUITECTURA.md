# Cómo se procesa un viaje en SITRAC 360

[Inicio](../../README.md) · [Instalación](INSTALACION.md) · [Demostración paso a paso](../../database/GUIA_DATOS_EXPOSICION.md)

Cuando Operaciones asigna un camión, necesita saber en ese momento si puede usarlo. El área de Combustible puede recibir la solicitud unos segundos después. SITRAC 360 usa **llamadas HTTP** para las decisiones que bloquean la asignación y **eventos de RabbitMQ** para avisar a otras áreas.

![Nginx dirige las peticiones al Gateway. Eureka registra nueve servicios que se apoyan en MySQL y RabbitMQ.](../arquitectura/sitrac360.svg)

## Cómo llega una petición al backend

1. Angular envía `/api/programaciones` al mismo origen que sirve la web. En Docker, [Nginx](../../sitrac-frontend/nginx.conf) reenvía la petición a `api-gateway:8080`.
2. El [Gateway](../../api-gateway/src/main/resources/application.yml) busca la ruta `lb://programacion-service`. Usa el registro de [Eureka](../../eureka-server) para encontrar una instancia.
3. [ProgramacionController](../../programacion-service/src/main/java/com/yankardev/sitrac/programacion/infrastructure/adapter/in/rest/ProgramacionController.java) valida el cuerpo de la petición. [ProgramacionService](../../programacion-service/src/main/java/com/yankardev/sitrac/programacion/application/service/ProgramacionService.java) aplica las reglas y consulta por OpenFeign a Pedidos, Conductores y Flota.
4. Si las validaciones pasan, el servicio guarda la programación, actualiza el pedido, reserva los recursos y publica el evento. El consumidor de Combustible crea la solicitud pendiente.

### Un pedido de 35 toneladas

Para transportar cal a granel, tanto el tracto como el semirremolque deben soportar al menos 35 toneladas. Una plataforma de 35 toneladas sirve para cemento en bolsa, pero se descarta en este caso porque la cal a granel requiere una **bombona**.

| Tipo de carga del pedido | Semirremolque requerido |
| --- | --- |
| `CAL_GRANEL` | `BOMBONA` |
| `CEMENTO_BOLSA` | `PLATAFORMA` |
| `MAQUINARIA`, `CARGA_ANCHA` o `ESPECIAL` | `CAMA_BAJA` |

También se comprueban la fecha, el estado `REGISTRADO` del pedido, la disponibilidad de los tres recursos y la vigencia de la licencia. Una segunda asignación del mismo conductor a otra programación activa devuelve `409 Conflict`. Un campo obligatorio ausente devuelve `400 Bad Request`.

## Qué pasa después de la programación

```mermaid
sequenceDiagram
    participant P as Programación
    participant R as RabbitMQ
    participant C as Combustible
    participant V as Viajes
    participant N as Notificaciones
    P-)R: PROGRAMACION_CREADA
    R-)C: Crear solicitud
    C->>P: Consultar programación
    P-->>C: Datos de la asignación
    Note over C: Se autorizan punto y galones
    C-)R: ABASTECIMIENTO_CONFIRMADO
    R-)N: Preparar aviso al conductor
    V->>P: Iniciar viaje
    P-->>V: Pedido en viaje
    V->>P: Finalizar viaje
    P-->>V: Pedido cerrado y recursos libres
    V-)R: VIAJE_FINALIZADO
    R-)N: Preparar constancia PDF del cliente
```

Los tres eventos pasan por el *exchange* de tipo `topic` llamado `sitrac.events`. Cada consumidor usa una cola específica.

| Clave de enrutamiento | Cola | Resultado |
| --- | --- | --- |
| `programacion.creada` | `sitrac.combustible` | [Solicitar combustible](../../combustible-service/src/main/java/com/yankardev/sitrac/combustible/solicitud/ProgramacionCreadaListener.java) para la programación. |
| `combustible.abastecimiento.confirmado` | `sitrac.notificaciones` | [Preparar el aviso](../../notification-service/src/main/java/com/yankardev/sitrac/notificacion/messaging/NotificacionListener.java) con punto y galones. |
| `viaje.finalizado` | `sitrac.notificaciones` | Generar la [constancia del servicio](../../notification-service/src/main/java/com/yankardev/sitrac/notificacion/service/ConstanciaPdfService.java) y registrar la comunicación. |

[Combustible](../../combustible-service/src/main/java/com/yankardev/sitrac/combustible/solicitud/SolicitudAbastecimientoService.java) busca primero una solicitud con el mismo `programacionId`. Si ya existe, la reutiliza. Para seguir un evento, compara el identificador de la programación con la solicitud y revisa `GET /api/notificaciones`.

### Estados durante el recorrido habitual

| Operación | Pedido | Programación | Viaje | Recursos |
| --- | --- | --- | --- | --- |
| Registrar el pedido | `REGISTRADO` | — | — | Libres |
| Asignar conductor y unidades | `PROGRAMADO` | `PROGRAMADA` | — | Reservados |
| Generar viaje | `PROGRAMADO` | `PROGRAMADA` | `PROGRAMADO` | Reservados |
| Confirmar salida | `EN_VIAJE` | `PROGRAMADA` | `EN_VIAJE` | Reservados |
| Finalizar | `FINALIZADO` | `FINALIZADA` | `FINALIZADO` | Libres |

[ViajeService](../../viaje-service/src/main/java/com/yankardev/sitrac/viaje/application/service/ViajeService.java) exige fecha y kilometraje de salida al iniciar. Al finalizar exige también los datos de llegada y rechaza un kilometraje final inferior al inicial. Se puede cancelar un viaje programado o en curso. Un viaje finalizado no puede volver a iniciarse.

## Mapa de servicios

Todas las rutas de la tabla son relativas a `http://localhost:8088` en Docker. El puerto de cada servicio sirve para diagnóstico. Los servicios comparten una instancia de MySQL con esquemas separados.

| Módulo | Puerto | Rutas principales |
| --- | --- | --- |
| [Acceso](../../auth-service) | 8081 | `POST /api/auth/login` |
| [Clientes](../../cliente-service) | 8082 | `/api/clientes` |
| [Pedidos](../../pedido-service) | 8083 | `/api/pedidos` |
| [Conductores](../../conductor-service) | 8084 | `/api/conductores` |
| [Flota](../../flota-service) | 8085 | `/api/tractos` y `/api/semirremolques` |
| [Programación](../../programacion-service) | 8086 | `/api/programaciones` |
| [Viajes](../../viaje-service) | 8087 | `/api/viajes` |
| [Combustible](../../combustible-service) | 8090 | `/api/combustible/solicitudes` y `/api/combustible/abastecimientos` |
| [Notificaciones](../../notification-service) | 8091 | `GET /api/notificaciones` |

## Límites de la demostración

- **Orden operativo.** El ejemplo confirma combustible antes de iniciar el viaje. Al generar un viaje, el servicio comprueba que la programación esté activa y que aún no tenga viaje. La confirmación de combustible no es un requisito de esa API.
- **Consistencia.** Las reservas realizan varias llamadas HTTP entre servicios. Si alguna falla, revisa el estado del pedido y de cada recurso antes de reintentar. No hay una única transacción que abarque todas las bases y la publicación de eventos.
- **Comunicaciones.** Con `SITRAC_MAIL_ENABLED=false`, el sistema genera el contenido y registra la simulación. Una constancia adjunta en el registro no acredita una entrega SMTP.
- **Acceso.** Los [roles de Angular](../../sitrac-frontend/src/app/app.routes.ts) controlan la navegación. La configuración de ejemplo está pensada para una máquina local con datos de prueba.

[Probar el escenario con Postman](../../database/GUIA_DATOS_EXPOSICION.md#probar-la-api-con-postman) · [Revisar pruebas y compilación](INSTALACION.md#comprobar-el-proyecto)
