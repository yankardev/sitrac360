# SITRAC 360 — Auditoría de cumplimiento y entrega final
**Fecha de corte:** 16/12/2026 · **Proyecto:** NEXCODE / SITRAC 360 · **Curso:** Proyecto Integrador (02423), VI ciclo, Cibertec.

## 1. Fuentes y criterio de evaluación
Se contrastaron: «6.- PR 2026 06 Proyecto Integrador (02423).pdf» (Plan del Proyecto), «Guía_del_curso.pdf», «Silabo_del_curso.pdf» y «Plantilla de Informe de Proyecto_Nivel 2 - IV-V-VI.docx»; el Jira SITRAC (42 incidencias / tablero 2 (9 Listo, 23 En revisión, 10 En curso)); y el código en `yankardev/sitrac360` rama `master`.

**Principio:** La presencia de código no prueba su funcionamiento. La integración real se acredita solo con respuestas, capturas y datos aportados por el equipo. Un flujo de CI exitoso no sustituye pruebas de usuario. No presentar tareas pendientes como finalizadas.

## 2. Matriz de entregables del Plan del Proyecto Cibertec

| Entregable obligatorio | Evidencia existente | Estado / acción antes de entregar |
|---|---|---|
| Presentación del proyecto | Informe y sustentación editables de 16/12/2026 ya elaborados en los archivos del equipo. | **REVISAR** contra plantilla y actualizar al cerrar pruebas/anexos. |
| Planteamiento del problema | Informe técnico previo y diagnóstico del transporte | **REVISAR** y conservar el problema de control de recursos y trazabilidad. |
| Justificación | Informe técnico previo, beneficiarios directos e indirectos | **REVISAR** la correspondencia con el alcance efectivamente validado. |
| Alcance, riesgos e interesados | `docs/REVISION_FINAL_SITRAC360.md`, `docs/PLAN_SPRINTS_CIERRE.md` | **COMPLETAR** matriz de riesgos e interesados con responsables. |
| Informe de viabilidad | Información técnica/económica preliminar | **AMPLIAR** evaluación técnica, operativa y económica como estimación, no ahorro medido. |
| Product Backlog | Historias `SITRAC-9` a `SITRAC-30` en Jira | **EXISTE**; confirmar priorización y criterios de aceptación en Jira. |
| Release Plan | `docs/PLAN_SPRINTS_CIERRE.md` | **EXISTE** con cuatro sprints de dos semanas; no atribuir fechas retrospectivas. |
| Sprint Backlogs | 42 tickets Jira y sprints 4–7 creados | **PARCIAL**: sprints se mantienen en `future`; explicar que es planificación, no evidencia de ceremonias. |
| Plan de pruebas | `docs/PLAN_PRUEBAS_CIERRE.md`; 19 JUnit | **ACTUALIZAR** con ejecución E2E real del 16/12. |
| Plan de integración continua | `.github/workflows/ci-spring-cloud.yml` y documento independiente | **COMPLETADO** como diseño y pipeline real; incluir capturas/run de Actions. |
| Informes de avance por sprint | `docs/INFORMES_AVANCE_SPRINTS_2026.md` | **RECONSTRUCCIÓN DOCUMENTAL** a partir de commits y pruebas; no inventar Daily/Review. |
| Archivo JSON del SKILL Watson Assistant | `sitrac-frontend/public/config/watson-orchestrate.json` es solo configuración pública, **NO skill** | **CRÍTICO PENDIENTE**: exportación real desde IBM o acuerdo escrito docente para equivalente de Agent Builder. |

**Contradicción documental:** El Plan del Proyecto indica **máximo 3** conclusiones y recomendaciones; la Plantilla de nivel 2 pide **al menos 3 conclusiones y al menos 2 recomendaciones**. Presentar exactamente **3 conclusiones y 3 recomendaciones** satisface ambos requisitos.

## 3. Requisitos de informe final

El informe según el Plan requiere: resumen, introducción, diagnóstico SEPTE con **al menos 3 variables y fuentes citadas al pie**, objetivos **mínimo 2 SMART**, justificación, alcance, productos y entregables, **máximo 3 conclusiones y recomendaciones**, glosario, bibliografía y anexos.

La plantilla añade adversidades, análisis comparativo (benchmarking), ubicación, organización, beneficiarios, cronograma, recursos, manual de usuario/instalación y APA 7. Formato: **A4, Arial 11, interlineado sencillo, márgenes superior/inferior 3 cm y laterales 2,5 cm**. Carátula con docente, integrantes, coordinador, ciclo, aula y semestre **reales**. No inventar estos datos si no están verificados.

## 4. Alcance funcional y evidencia real de la PC de demostración

| Escenario | Evidencia aportada | Resultado |
|---|---|---|
| Infraestructura sin Docker | 13 de 13 puertos activos, JDK 21, MySQL 3306, RabbitMQ 5672 | Aprobado en entorno local. |
| Lectura APIs por Gateway | 5 GET: Programación, Viajes, Solicitudes, Abastecimientos y Notificaciones | Cinco respuestas HTTP 200. |
| Dashboard Angular | 9 pedidos, 1 viaje en curso, 5 unidades disponibles, 1 en mantenimiento (captura histórica) | Panel conectado sin avisos de servicios caídos. |
| Programación → combustible | PROG-0004 → SOL-0001 | Solicitud generada automáticamente mediante el evento. |
| Confirmación abastecimiento | Base Pacasmayo, Tanque 01; 50,000 galones; `estado=CONFIRMADA` | Confirmado y persistido, `GET /api/combustible/solicitudes` HTTP 200. |
| Evento a conductor | 2 intentos OMITIDA sin email; 1 intento SIMULADA tras registrar correo | Mensaje procesado y registrado. **No email real SMTP.** |
| Finalizar VIA-0004 | Viaje FINALIZADO, Programación FINALIZADA, Pedido FINALIZADO | Estados sincronizados por GET. |
| Liberar recursos | Conductor 1 `disponible=True`, T1A-201 y S1A-301 `DISPONIBLE` | Aprobado por API. |
| Evento al cliente | 1 registro `VIAJE_FINALIZADO`, estado SIMULADA, constancia PDF generada en memoria | **No afirma correo SMTP ni archivo descargado/inspeccionado.** |
| IBM agente Live | Orchestrate Trial, Agent Builder publicado, chat cargado en Angular, pregunta GPS respondió | Comunicación de chat real; corrección de respuesta GPS y verificación final de idioma pendientes. |
| IBM JSON | Configuración de integración pública en `public/config/` | **No equivale al skill exportado.** |

Fuente de pruebas: capturas y respuestas PowerShell proporcionadas por el equipo durante el 15–16/12/2026; ver `docs/REGISTRO_PRUEBAS_REALES_2026-12-16.md`.

## 5. Riesgos y pendientes prioritarios para la presentación

**P0 — Bloqueantes académicos**
1. **Exportar JSON auténtico del skill** desde IBM, o conseguir confirmación del docente sobre exportación equivalente de watsonx Orchestrate Agent Builder. El JSON web de `orchestrationID` **no sirve** como skill.
2. **Revisar informe y presentación editables ya generados**, con portada, anexos y capturas finales. No exponer el PDF antiguo que dice «IBM pendiente» o «demostración pendiente».
3. **Verificar archivos exactos que serán entregados** en el aula virtual; el GitHub público no reemplaza automáticamente los `.docx`/`.pptx` solicitados.

**P1 — Calidad de sustentación**
4. Registrar al menos un caso negativo real (pedido inválido, licencia vencida o recurso ocupado) con entrada, respuesta esperada y observada.
5. Completar matriz de 10 preguntas del asistente + fallback y porcentaje de aciertos; corregir alucinación de «GPS en Flota/Viajes» y desplegar nueva versión IBM.
6. Mostrar screenshot de **PDF real** o su archivo de constancia si el sistema no expone descarga, y explicar honestamente que se genera como adjunto en memoria.
7. Confirmar UI del chat completamente en español desde Angular después de `updateLocale('es')` y configuración de idiomas IBM.

**P2 — Posterior a la demostración**
8. Volver a activar `Embed Security` de IBM y, para producción, implementar JWT firmado por backend.
9. Cambiar credenciales demo, endurecer autorización backend, observabilidad, pruebas de concurrencia y tolerancia a fallos parciales.
10. Configurar SMTP solo si se exige correo real; actualmente notificación en modo demostración es una decisión explícita.

## 6. Evidencias que conviene capturar en la sustentación

- GitHub `master` y el último CI exitoso: https://github.com/yankardev/sitrac360/actions
- Jira: https://sitrac360.atlassian.net/jira/software/projects/SITRAC/boards/2
- Eureka: `http://localhost:8761` mostrando servicios UP.
- Angular Dashboard, Clientes/Pedidos, Programación, Combustible, Viajes, Notificaciones.
- Caso válido y caso inválido, con mensaje exacto.
- IBM Chat **respondiendo desde Angular**, no solo el lanzador.
- Captura del informe, Release Plan, pruebas y datos verificados.

## 7. Guion de demostración recomendado (15–20 minutos)

1. **2 min** — problema, objetivo SMART, roles y alcance (sin prometer funciones inexistentes como GPS).
2. **2 min** — arquitectura Angular → Gateway → Spring Boot / Eureka / MySQL y RabbitMQ.
3. **3 min** — pedido válido y validación negativa.
4. **4 min** — programación, recurso reservado y solicitud automática de combustible.
5. **3 min** — confirmación, evento RabbitMQ y notificación al conductor (demo).
6. **3 min** — inicio/cierre de viaje, estados sincronizados, liberación de recursos, notificación y PDF (demo).
7. **2 min** — chat IBM real y respuesta segura a pregunta GPS.
8. **1 min** — Jira, GitHub Actions, pruebas automatizadas y conclusiones.

**Contingencia:** si el equipo de exposición no ejecuta todos los servicios, usar las capturas auténticas existentes y declarar el alcance de esa evidencia. No inventar resultados ni atribuirlos a una ejecución nueva.

## 8. Estado global
**MVP principal probado en la PC original.** **Pendientes académicos reales**: exportación IBM, revisión final de informe/presentación editables ya elaborados, formalización de informes sprint y anexos de evidencias de aceptación. Jira se ha actualizado por evidencia; los cuatro sprints permanecen en estado `future` y no deben presentarse como sprints ejecutados formalmente sin registro.


## Actualización de cierre técnico
- Revisión de Jira al 16/12: 42 incidencias confirmadas; no cambiar estados sin evidencia.
- Generador de constancia PDF ejecutado aisladamente usando Java 21 y datos ficticios; archivo A4 de una página abierto y revisado visualmente. No es constancia del viaje 4 ni prueba de envío SMTP.
- Nuevas pruebas automáticas de PDF y artefacto CI propuestos, pendientes de verificación del pipeline.
- Ver [Cierre de aceptación y evidencias](CIERRE_ACEPTACION_Y_EVIDENCIAS.md) para instrucciones de pruebas negativas, matriz de IBM, criterios de cierre y checklist documental.
