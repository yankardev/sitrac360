# SITRAC 360 — Informes de avance por Sprint (basados en evidencias)
**Fecha de consolidación: 16/12/2026.** **Advertencia:** Los cuatro sprints Jira (IDs 4, 5, 6, 7, tablero 2) figuran como **`future`**, sin fechas de inicio y fin ni registros de ceremonia. Por ello, las secciones siguientes son **informes retrospectivos de incrementos técnicos**, no pruebas de que se hayan ejecutado Daily Scrum, Sprint Planning, Reviews o Retrospectives en fechas específicas. Las semanas 1–8 del Release Plan son **planificación propuesta**, no fechas históricas verificadas.

## Sprint 1 — Consolidación operativa
**Objetivo planificado:** comprobar la solución SITRAC heredada, arquitectura, acceso por roles, datos de clientes/pedidos, conductores/flota y programación.

**Product Backlog / Sprint Backlog referido:** SITRAC-9, 10, 11, 12, 13, 14, 15, 16.

**Incrementos verificables:**
- Existe frontend Angular, módulos y rutas protegidas por roles.
- Existen microservicios Java Spring Boot, API Gateway, Eureka, persistencia MySQL y OpenFeign.
- Inicio de perfil Completo en Windows sin Docker comprobado posteriormente: 13/13 puertos activos y cinco consultas GET del Gateway en HTTP 200.
- Regla de negocio de pedido y programación cubierta con 19 pruebas unitarias en la revisión final.

**Criterios aún por demostrar:** autenticación negativa/roles backend y escenarios inválidos E2E, con capturas. Las pruebas integradas fueron posteriores al planteamiento del Sprint, sin fecha de ceremonia acreditada.

**Evidencia:** `src` de microservicios, `sitrac-frontend/`, `docs/PLAN_PRUEBAS_CIERRE.md`, CI.

## Sprint 2 — Asistente virtual y refinamiento
**Objetivo planificado:** mejorar validaciones de pedidos y programación, configurar IBM y probar respuestas.

**Product Backlog / Sprint Backlog referido:** SITRAC-17 a 22, SITRAC-38 a 40.

**Incrementos verificables:**
- Pull Requests #1–#7 reforzaron reglas de pedidos, programación, scripts locales y pruebas.
- Se creó un agente real **SITRAC 360 - Asistente Virtual** en IBM watsonx Orchestrate Trial y se desplegó en **Live**.
- PR #13 incorporó script oficial al Angular `/asistente`; PR #14 corrigió espacio vacío, #15 mensaje de autenticación, #16 localización.
- Se efectuó conversación real desde Angular: consulta sobre GPS de T1A-201; el agente reconoció falta de acceso a datos en vivo, pero añadió una función GPS no implementada en los módulos, que requiere corrección.
- El proveedor migró de Watson Assistant tradicional a Orchestrate; **no** se ha recibido el archivo `action-skill.json` exigido por la guía académica.

**Criterios pendientes:** al menos 10 casos/variantes y fallback con porcentaje de aciertos; actualización de versión IBM tras corrección de GPS; exportación JSON o aprobación de formato equivalente por el docente.

**Evidencia:** `docs/IBM_WATSONX_ORCHESTRATE_INTEGRACION.md`, `docs/WATSON_CATALOGO_ACCIONES.md`, PR #13–#16, capturas IBM y Angular.

## Sprint 3 — Integración operativa
**Objetivo planificado:** comprobar programación, abastecimiento, mensajería, viaje, liberación de recursos, notificaciones y PDF.

**Product Backlog / Sprint Backlog referido:** SITRAC-23 a 30.

**Incrementos verificables (16/12):**
- `PROG-4 → SOL-1` generada por `PROGRAMACION_CREADA` mediante RabbitMQ.
- `SOL-1` confirmada por 50 galones; un nuevo intento de notificación en modo demo se registró como `SIMULADA`.
- Viaje 4, programación 4 y pedido 4 se consultaron con estados finales correctos.
- Conductor 1, tracto T1A-201 y semirremolque S1A-301 recuperaron disponibilidad.
- Un evento de cierre generó notificación al cliente en modo demo y la UI reporta constancia PDF preparada.
- Dashboard combinó pedidos, viajes y flota; registros HTTP 200.

**Criterios pendientes:** un escenario negativo real de integración y verificación visual del contenido real de la constancia PDF; no hay evidencias de envío de correo SMTP, que está desactivado.

**Evidencia:** `docs/REGISTRO_PRUEBAS_REALES_2026-12-16.md`, Jira SITRAC-29 y capturas aportadas por el equipo.

## Sprint 4 — Calidad, CI y entrega
**Objetivo planificado:** endurecer pruebas, documentar, operar sin Docker, consolidar evidencias y sustentar.

**Product Backlog / Sprint Backlog referido:** SITRAC-31 a 37.

**Incrementos verificables:**
- 19 pruebas JUnit y GitHub Actions en `master`: Maven `verify`, Angular, docker-compose config y parse PowerShell.
- Scripts `Start-SITRAC360.ps1`, `Test-SITRAC360.ps1`, `Stop-SITRAC360.ps1`; ejecución real con 13 puertos.
- Manual de instalación sin Docker, guía de transferencia a otra PC, planes de pruebas, repositorio de diagramas.
- Auditoría académica de cumplimiento sobre el Plan del Proyecto Cibertec y su plantilla.

**Criterios pendientes:** informe final ajustado a evidencia, diapositivas actuales y editables, archivo JSON real de IBM, anexos de pruebas negativas y responsables/roles Scrum validados por el grupo.

**Evidencia:** `.github/workflows/ci-spring-cloud.yml`, `docs/MANUAL_WINDOWS_SIN_DOCKER.md`, `docs/ENTREGA_FINAL_2026-12-16.md`.

## Registro de impedimentos y lecciones
1. **Windows bloqueó JAR al recompilar:** PR #10 corrigió la compilación incremental de módulos que no están escuchando.
2. **Viajes no estaba disponible por Gateway inicialmente:** se verificó servicio HTTP directo y se resolvió el enrutamiento/registro; posteriormente Gateway HTTP 200.
3. **RabbitMQ con usuario personalizado:** se configuraron variables y el viaje-service fue armonizado (PR #12), sin guardar claves privadas.
4. **Notificación al conductor sin email:** dos OMITIDA; PR #11 permite reintento y se registró SIMULADA tras aportar correo.
5. **IBM Embed Security:** el widget cargaba pero fallaba autenticación; prueba anónima de bajo riesgo permitió conversación. Debe restaurarse seguridad y usarse JWT para producción.
6. **Migración del producto IBM:** Agent Builder no garantiza exportar el skill JSON del Assistant Builder legado; requisito abierto.

## Responsables y firma del equipo
El equipo NEXCODE debe confirmar quién ejerció Product Owner, Scrum Master y Developers durante la planificación real y aportar registros genuinos si existen. No adjudicar retrospectivamente roles o reuniones sin evidencia.

## Definición de terminado real
Una historia se marca **Listo** solo cuando existe código en `master`, CI (si corresponde), criterio de aceptación probado y evidencia; se deja **En revisión** cuando falta verificación positiva/negativa o evidencia formal; **En curso** si la tarea está incompleta. Los sprints Jira siguen **future** hasta que el equipo valide los períodos y decida su gestión en la herramienta.
