# SITRAC 360 · Revisión final del Proyecto Integrador

## Estado verificado en GitHub

- Java 21, Spring Boot, Angular 22, MySQL, Eureka, Gateway y RabbitMQ están presentes en el código heredado de SITRAC.
- Pruebas unitarias confirmadas por salida de Maven compartida por el desarrollador: 4 pruebas de pedidos y 5 de programación, sin fallos (noviembre 2026).
- Pull Requests #1 y #2 integrados a `master`.
- La configuración del chat de IBM se agrega como **integración preparada**; no se considera operativo hasta insertar los IDs reales, crear las acciones y comprobarlo en un navegador.
- Las pruebas unitarias con Mockito **no** sustituyen las pruebas de integración con MySQL, Feign y RabbitMQ.

## Ruta mínima de demostración sin Docker

**Previo**: Java 21, Node/NPM, MySQL y RabbitMQ operativos en Windows. Mantener contraseñas fuera del repositorio.

1. Confirmar puertos locales: MySQL 3306, RabbitMQ 5672; verificar credenciales de ambas instalaciones.
2. Crear en MySQL un usuario de aplicación con permisos limitados y bases `sitrac_auth`, `sitrac_clientes`, `sitrac_pedidos`, `sitrac_conductores`, `sitrac_flota`, `sitrac_programaciones` y las demás bases que correspondan a servicios que se levantarán. El código de cada servicio incluye URL predeterminada y `ddl-auto=update`; para la revisión usar **datos ficticios** y respaldar antes de importar scripts SQL.
3. En PowerShell, configurar `MYSQL_USER` y `MYSQL_PASSWORD` **solo en la sesión** (no guardarlos en Git) o usar variables de entorno de Run Configurations de IntelliJ.
4. Ejecutar `eureka-server` (8761), `auth-service` (8081), `cliente-service` (8082), `pedido-service` (8083), `conductor-service` (8084), `flota-service` (8085), `programacion-service` (8086) y `api-gateway` (8080) según el recorrido de demostración. Para pruebas de abastecimiento y cierre será necesario iniciar los servicios adicionales y configurar RabbitMQ.
5. Desde `sitrac-frontend` ejecutar `npm ci`, luego `npm start`; abrir `http://localhost:4200`.
6. Demostrar inicio de sesión, alta de cliente, registro de pedido válido, rechazo de pedido inválido, consulta de disponibilidad y programación del viaje; guardar capturas reales y respuestas HTTP.
7. Abrir la ruta `/asistente` para mostrar IBM Watson si la integración ya se encuentra configurada.

**Importante:** esta es una guía operativa; la ejecución completa y las credenciales de la PC deben ser verificadas localmente antes de declarar el sistema como funcional.

## Evidencias exigidas para la revisión

| Entregable | Evidencia |
| --- | --- |
| Scrum | Product Backlog priorizado, Release Plan, Sprint Backlogs, avances y retrospectivas |
| Código | Repositorio SITRAC 360, clases, entidades, controladores, servicios y commits |
| Pruebas | Logs Maven, resultados esperados/reales, capturas de API, pruebas de integración |
| CI | Pipeline GitHub Actions con Maven **sin omitir pruebas** y compilación Angular |
| Watson | Asistente real con acciones probadas, integración web y exportación JSON desde IBM |
| Diseño | Diagramas de arquitectura, clases y datos actualizados al alcance real |
| Informe | Resumen, introducción, SEPTE, objetivos SMART, justificación, alcance, entregables, conclusiones, recomendaciones, glosario y bibliografía |
| Sustentación | Recorrido reproducible, evidencias auténticas y responsabilidades del equipo |

## Criterios para declarar 'terminado'

- El proceso se ejecuta en la máquina donde se expondrá.
- Los datos se guardan y consultan en MySQL (no mocks).
- No aparecen errores críticos durante la demostración.
- Los miembros pueden explicar la lógica y sus aportes.
- Watson responde preguntas reales y su JSON se obtiene desde el servicio de IBM.
- El informe coincide con la versión del código y con Jira.

Documentación base: Plan de Proyecto de Proyecto Integrador de Cibertec (2026), Guía del curso y sílabo.
