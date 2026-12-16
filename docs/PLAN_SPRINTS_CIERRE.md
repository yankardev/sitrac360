# SITRAC 360 — Release Plan y seguimiento de Sprint

**Fuentes:** proyecto Jira SITRAC (tablero 2); plan de Proyecto Integrador Cibertec, sexta etapa, 2026; repositorio `yankardev/sitrac360`.

**Trazabilidad y fechas:** Los cuatro Sprints de Jira están planificados como bloques de **dos semanas** y no tienen fechas de inicio y fin registradas como hitos históricos. Este documento reconstruye el *orden previsto* del trabajo por semana del Release Plan. No atribuye tareas, ceremonias o ejecución a días en los que no existe evidencia. Los commits reales conservan su fecha.

| Sprint | Ventana del Release Plan | Actividades planificadas | Jira | Evidencia para cierre |
|---|---|---|---|---|
| 1. Consolidación operativa | Semanas 1–2 | Revisar SITRAC previo, clases, entidades y funciones; autenticación, clientes, pedidos, conductores, flota y programación | SITRAC-9 a SITRAC-16 | CRUD, diagramas, pantallas y pruebas de funcionamiento |
| 2. Asistente y refinamiento | Semanas 3–4 | Mejorar validaciones; integrar interfaz IBM Watson, definir acciones, probar consultas | SITRAC-17 a 22; SITRAC-38 a 40 | JUnit, CI, chat IBM con respuestas y capturas |
| 3. Integración operativa | Semanas 5–6 | Solicitudes de combustible, confirmaciones, viajes, notificaciones, PDF e indicadores | SITRAC-23 a 30 | Flujos persistidos en MySQL y mensajería RabbitMQ |
| 4. Calidad y entrega | Semanas 7–8 | Pruebas, integración continua, despliegue local, manuales, exportación Watson JSON y sustentación | SITRAC-31 a 37 | Evidencias completas, informe editable y presentación |

## Entregables y resultados comprobados

- **Sprint 1:** el repositorio contiene controladores REST, entidades, adaptadores de persistencia y Angular. En el entorno local de exposición se validaron 13/13 puertos y 5 GET HTTP 200 (16/12). Faltan capturas finales de roles/validaciones negativas.
- **Sprint 2:** pruebas JUnit ampliadas a 19, CI Maven `verify` exitoso; PR #13–#16 integraron agente real IBM watsonx Orchestrate **Live** a Angular y se probó conversación. Pendientes: precisión GPS, 10 pruebas + fallback, interfaz completamente en español y skill JSON académico.
- **Sprint 3:** pruebas reales del 16/12 confirman PROG-4→SOL-1, 50 galones confirmados, eventos RabbitMQ, notificaciones simuladas, VIA-4/PED-4/PROG-4 finalizados y conductor/tracto/semirremolque disponibles. Falta prueba negativa E2E y examinar adjunto PDF.
- **Sprint 4:** CI 3 jobs exitosos, manual Windows sin Docker y pruebas de la PC. Exportación JSON real IBM e informe/presentación vigentes siguen pendientes para la entrega; ver auditoría final.

## Definición de terminado (DoD)

1. Código confirmado en `master` tras revisión de PR y CI aprobada.
2. Criterios de aceptación comprobados con casos válidos e inválidos.
3. Evidencia reproducible: log, captura auténtica, commit y fecha real.
4. Integración comprobada con MySQL, RabbitMQ y API Gateway donde corresponda.
5. Jira enlaza el artefacto real y muestra estado coherente.
6. Informe, manual y presentación coinciden con el producto; no inventan asistencias a Daily Scrum.

## Retrospectiva global de cierre (basada en evidencia)

**Fortalezas:** Reutilización de arquitectura Spring Boot/Angular, modularidad, Pull Requests revisables, diecinueve pruebas unitarias verificadas, flujo RabbitMQ real y CI automatizada.

**Mejoras:** Reducir trabajo manual al levantar servicios sin Docker, ampliar integración HTTP/DB, proteger el acceso backend, y revisar consistencia al producirse fallos parciales entre servicios.

**Obstáculos y acciones:** La indisponibilidad de Docker exigió arranque local, que ya fue validado. La seguridad del chat embebido IBM impidió inicialmente conversar y se ajustó temporalmente para demo; el chat ya respondió. Resta exportación de un JSON académico compatible y restablecimiento de seguridad para producción.

> Este documento organiza el trabajo según el calendario lógico del curso, **no certifica retrospectivamente cumplimiento de fechas**.


## Consolidación de evidencias y entregables

- [Informes de avance por Sprint](INFORMES_AVANCE_SPRINTS_2026.md)
- [Registro E2E de pruebas reales](REGISTRO_PRUEBAS_REALES_2026-12-16.md)
- [Auditoría de entrega Cibertec](ENTREGA_FINAL_2026-12-16.md)
- [Plan de integración continua](PLAN_INTEGRACION_CONTINUA.md)

**Los cuatro sprints Jira continúan en estado future.** Estos reportes no certifican fechas de ceremonia que no constan registradas.
