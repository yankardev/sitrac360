# SITRAC 360 · Transporte de carga pesada

[![Integración continua](https://github.com/yankardev/sitrac360/actions/workflows/ci-spring-cloud.yml/badge.svg?branch=master)](https://github.com/yankardev/sitrac360/actions/workflows/ci-spring-cloud.yml)

**¿Se puede asignar este camión a un nuevo viaje?** SITRAC 360 comprueba que el conductor esté disponible, que el tracto soporte la carga y que el semirremolque sea el adecuado. Al confirmar la programación, solicita el combustible. Al cerrar el viaje, libera los recursos y genera la constancia en PDF.

[Ver el viaje paso a paso](database/GUIA_DATOS_EXPOSICION.md) · [Instalar con Docker](docs/guia/INSTALACION.md) · [Explorar la arquitectura](docs/guia/ARQUITECTURA.md) · [Probar la API](database/GUIA_DATOS_EXPOSICION.md#probar-la-api-con-postman)

[![Panel de SITRAC 360 con pedidos, programaciones y viajes de demostración](docs/capturas/dashboard.png)](database/GUIA_DATOS_EXPOSICION.md)

## Una prueba con 35 toneladas de cal

El pedido `PED-0004` va de **Pacasmayo a Trujillo**. La API rechaza con `409 Conflict` el primer intento de asignación porque el conductor ya tiene un viaje programado. Con un conductor disponible, el tracto `T1A-201` y la bombona `S1A-301`, acepta el pedido y genera la solicitud de combustible.

| [Programar el viaje](docs/capturas/programacion.png) | [Autorizar 75 galones](docs/capturas/autorizacion.png) | [Cerrar el recorrido](docs/capturas/cierre.png) |
| --- | --- | --- |
| [![Pedido y unidades](docs/capturas/programacion.png)](docs/capturas/programacion.png) | [![Formulario de combustible](docs/capturas/autorizacion.png)](docs/capturas/autorizacion.png) | [![Viaje finalizado](docs/capturas/cierre.png)](docs/capturas/cierre.png) |

## Ejecutar en local

Con Git y Docker Compose v2, abre una terminal y ejecuta estos comandos.

```bash
git clone https://github.com/yankardev/sitrac360.git
cd sitrac360
docker compose up -d --build --wait --wait-timeout 420
```

Abre [localhost:4200](http://localhost:4200) e ingresa con `admin.sitrac` y `Admin123*`. En un entorno nuevo se cargan los datos de prueba con el correo en modo simulado. Usa `docker compose down` para detener los servicios y conservar los datos.

[Ver los perfiles de acceso](database/GUIA_DATOS_EXPOSICION.md#entrar-al-sistema) · [Resolver problemas de arranque](docs/guia/INSTALACION.md#solucionar-problemas) · [Ejecutar en Windows sin Docker](docs/MANUAL_WINDOWS_SIN_DOCKER.md)

## Arquitectura

El proyecto integra **Angular 22** con nueve servicios en **Java 21 y Spring Boot**. Spring Cloud Gateway dirige las peticiones y Eureka registra las instancias. Programación consulta la disponibilidad por HTTP con OpenFeign. RabbitMQ distribuye los eventos de programación, abastecimiento y cierre.

[![Arquitectura con Gateway, Eureka, nueve servicios, MySQL y RabbitMQ](docs/arquitectura/sitrac360.svg)](docs/guia/ARQUITECTURA.md)

### Dónde empezar a leer el código

| Pregunta | Implementación |
| --- | --- |
| ¿Qué impide asignar dos veces al mismo conductor? | [Validaciones de programación](programacion-service/src/main/java/com/yankardev/sitrac/programacion/application/service/ProgramacionService.java) |
| ¿Cómo se genera la solicitud cuando se reserva el camión? | [Consumidor de RabbitMQ](combustible-service/src/main/java/com/yankardev/sitrac/combustible/solicitud/ProgramacionCreadaListener.java) y [servicio de combustible](combustible-service/src/main/java/com/yankardev/sitrac/combustible/solicitud/SolicitudAbastecimientoService.java) |
| ¿Qué pasa si la lectura final del odómetro es menor que la inicial? | [Reglas del viaje](viaje-service/src/main/java/com/yankardev/sitrac/viaje/application/service/ViajeService.java) |
| ¿Cómo se genera la constancia para el cliente? | [Procesamiento de eventos](notification-service/src/main/java/com/yankardev/sitrac/notificacion/messaging/NotificacionListener.java) y [generador de PDF](notification-service/src/main/java/com/yankardev/sitrac/notificacion/service/ConstanciaPdfService.java) |

## Pruebas y documentación

- **22 pruebas de Java** cubren pedidos, programación y [constancias PDF de ejemplo](docs/guia/constancia-prueba-ficticia.pdf). Consulta [cómo ejecutarlas y qué comprueban](docs/guia/INSTALACION.md#comprobar-el-proyecto).
- **[Colección de Postman](docs/postman/SITRAC_FINAL.postman_collection.json)** con 25 solicitudes para reproducir el caso en una instalación nueva. [Instrucciones y respuestas esperadas](database/GUIA_DATOS_EXPOSICION.md#probar-la-api-con-postman).
- **[Recorrido en Docker](https://github.com/yankardev/sitrac360/actions/workflows/capturas.yml)** para verificar el flujo y obtener capturas de Angular con datos de ejemplo. [Código de la prueba](docs/guia/capturas.cjs) · [Ejecución con 41 comprobaciones de Postman aprobadas](https://github.com/yankardev/sitrac360/actions/runs/52215146151).

<details>
<summary>Material del proyecto integrador y trabajo en equipo</summary>

- [Plan y trazabilidad de los sprints](docs/PLAN_SPRINTS_CIERRE.md)
- [Plan de pruebas](docs/PLAN_PRUEBAS_CIERRE.md) y [criterios de aceptación](docs/CIERRE_ACEPTACION_Y_EVIDENCIAS.md)
- [Registro de pruebas del 16 de diciembre de 2026](docs/REGISTRO_PRUEBAS_REALES_2026-12-16.md)
- [Continuar el desarrollo en otra PC](docs/COMO_CONTINUAR_EN_OTRA_PC.md)
- [Integración opcional con IBM watsonx Orchestrate](docs/IBM_WATSONX_ORCHESTRATE_INTEGRACION.md) y [catálogo de acciones](docs/WATSON_CATALOGO_ACCIONES.md)

</details>
