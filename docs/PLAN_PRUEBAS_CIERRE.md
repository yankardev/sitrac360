# SITRAC 360 — Plan de pruebas (Cibertec 2026)

**Criterio de evidencia:** una prueba unitaria con Mockito no comprueba interacción real con MySQL, OpenFeign ni RabbitMQ. Cada caso registra fecha **real** y resultado observado, no estimado.

| ID | Área | Condición y resultado esperado | Estado / fuente |
|---|---|---|---|
| UT-01 | Pedido | Origen Trujillo y destino ` TRUJILLO ` → rechazar | PR #1, aprobado en noviembre |
| UT-02 | Pedido | Origen vacío → rechazar | PR #1 |
| UT-03 | Pedido | Toneladas 0 → rechazar | PR #1 |
| UT-04 | Pedido | Datos válidos, cliente simulado activo → REGISTRADO | PR #1 |
| UT-05 | Programación | Conductor ocupado → rechazo | PR #2 |
| UT-06 | Programación | Tracto ocupado → rechazo | PR #2 |
| UT-07 | Programación | Semirremolque ocupado → rechazo | PR #2 |
| UT-08 | Programación | Licencia vencida → rechazo | PR #2 |
| UT-09 | Programación | Recursos válidos → estado PROGRAMADA | PR #2 |
| UT-10 | Programación | Fecha pasada → rechazo | Rama de cierre; pendiente CI antes de certificar |
| UT-11 | Programación | Fecha nula → rechazo | Rama de cierre; pendiente CI |
| UT-12 | Programación | Toneladas mayores a capacidad del tracto → rechazo | Rama de cierre; pendiente CI |
| UT-13 | Programación | Tracto sin capacidad → rechazo | Rama de cierre; pendiente CI |
| IT-01 | MySQL | Crear y volver a consultar cliente en otra petición | **Pendiente prueba aislada con captura**; hay clientes existentes accesibles en dashboard |
| IT-02 | MySQL | Crear pedido, validarlo y consultarlo | **Pendiente registro de alta y lectura con captura**; ya se probó un pedido asociado a PROG-4 |
| IT-03 | OpenFeign | Programar viaje, reservar recursos y consultar estados | **PASS (16/12)** PROG-4 creada y recursos bloqueados/liberados; agregar captura Feign/log |
| IT-04 | RabbitMQ | Programación creada → solicitud combustible pendiente | **PASS (16/12)** PROG-4 → SOL-1 generada; después confirmada |
| IT-05 | RabbitMQ | Combustible confirmado → notificación/log al conductor | **PASS (16/12)** 2 registros OMITIDA y 1 SIMULADA; no hubo SMTP real |
| IT-06 | Viajes | Iniciar/finalizar viaje y liberar recursos | **PASS (16/12)** VIA-4/PROG-4/PED-4 finalizados; conductor1 y T1A-201/S1A-301 disponibles |
| IT-07 | IBM | Conversaciones con al menos dos formulaciones por acción | **PARCIAL:** chat Live respondía desde Angular; falta matriz de 10 preguntas y fallback |
| IT-08 | IBM | Descargar exportación JSON de skill/acciones | **BLOQUEADO:** no existe exportación JSON verificada del skill legado; Agent Builder ≠ action-skill |
| CI-01 | GitHub | Maven `verify` y Angular `npm run build` en PR | **PASS** CI master 3 jobs; ver GitHub Actions y evidencia JUnit |

## Registro obligatorio por caso
`ID | fecha real | commit | datos de entrada | salida esperada | salida observada | OK/FALLA/BLOQUEADO | evidencia | responsable`

### Riesgos no cubiertos solo con tests unitarios
- La programación actual combina persistencia y actualizaciones remotas; en fallos parciales puede quedar estado inconsistente.
- La consulta de disponibilidad por lectura previa no evita por sí sola la doble asignación concurrente.
- La seguridad de la aplicación heredada es apropiada para una **demostración académica controlada**, no para exposición pública sin autenticación y autorización backend fortalecidas.
- No declarar cobertura real de integración hasta ejecutar en el ambiente de demostración.


## Pruebas reales detalladas (16/12/2026)

Ver [REGISTRO_PRUEBAS_REALES_2026-12-16.md](REGISTRO_PRUEBAS_REALES_2026-12-16.md) para datos de entrada, resultados esperados/observados, estado y límites. **Falta una prueba negativa E2E**, aunque haya 19 JUnit aprobadas; no marcar como aceptación completa si aún no se verificó.
