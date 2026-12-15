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

- **Sprint 1:** el repositorio contiene controladores REST, entidades, adaptadores de persistencia y la aplicación Angular. La prueba integrada de todas las pantallas en el equipo de exposición aún necesita registro.
- **Sprint 2:** PR #1 y #2 contienen 9 tests de servicios aprobados según logs de noviembre de 2026. PR #3 incorporó pantalla del asistente y el flujo de CI con Maven `verify`; la ejecución de GitHub Actions fue exitosa. **El Watson de IBM no funciona sin configurar sus identificadores y acciones.**
- **Sprint 3:** existe código de `combustible-service`, `viaje-service`, `notification-service` y RabbitMQ en GitHub. Su integración real debe probarse en el equipo del usuario.
- **Sprint 4:** CI, manual de ejecución sin Docker, plan de pruebas e informe/presentación. La exportación real de IBM y capturas deben anexarse tras ejecutar.

## Definición de terminado (DoD)

1. Código confirmado en `master` tras revisión de PR y CI aprobada.
2. Criterios de aceptación comprobados con casos válidos e inválidos.
3. Evidencia reproducible: log, captura auténtica, commit y fecha real.
4. Integración comprobada con MySQL, RabbitMQ y API Gateway donde corresponda.
5. Jira enlaza el artefacto real y muestra estado coherente.
6. Informe, manual y presentación coinciden con el producto; no inventan asistencias a Daily Scrum.

## Retrospectiva global de cierre (basada en evidencia)

**Fortalezas:** Reutilización de arquitectura Spring Boot/Angular, modularidad, revisión mediante Pull Request, nueve pruebas unitarias verificadas y CI automatizada.

**Mejoras:** Reducir trabajo manual al levantar servicios sin Docker, ampliar integración HTTP/DB, proteger el acceso backend, y revisar consistencia al producirse fallos parciales entre servicios.

**Obstáculos y acciones:** La indisponibilidad de Docker en el equipo exige arranque local; la ausencia de credenciales y acciones de IBM impide validar el asistente real. Solución prevista: scripts locales, cuentas/datos de prueba, y exportación IBM realizada desde el panel correspondiente.

> Este documento organiza el trabajo según el calendario lógico del curso, **no certifica retrospectivamente cumplimiento de fechas**.
