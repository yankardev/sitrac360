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
| IT-01 | MySQL | Crear y volver a consultar cliente en otra petición | Pendiente PC real |
| IT-02 | MySQL | Crear pedido, validarlo y consultarlo | Pendiente PC real |
| IT-03 | OpenFeign | Programar viaje, reservar recursos y consultar estados | Pendiente PC real |
| IT-04 | RabbitMQ | Programación creada → solicitud combustible pendiente | Pendiente PC real |
| IT-05 | RabbitMQ | Combustible confirmado → notificación/log al conductor | Pendiente PC real |
| IT-06 | Viajes | Iniciar/finalizar viaje y liberar recursos | Pendiente PC real |
| IT-07 | IBM | Conversaciones con al menos dos formulaciones por acción | Pendiente instancia IBM |
| IT-08 | IBM | Descargar exportación JSON de skill/acciones | Pendiente instancia IBM |
| CI-01 | GitHub | Maven `verify` y Angular `npm run build` en PR | Pipeline disponible |

## Registro obligatorio por caso
`ID | fecha real | commit | datos de entrada | salida esperada | salida observada | OK/FALLA/BLOQUEADO | evidencia | responsable`

### Riesgos no cubiertos solo con tests unitarios
- La programación actual combina persistencia y actualizaciones remotas; en fallos parciales puede quedar estado inconsistente.
- La consulta de disponibilidad por lectura previa no evita por sí sola la doble asignación concurrente.
- La seguridad de la aplicación heredada es apropiada para una **demostración académica controlada**, no para exposición pública sin autenticación y autorización backend fortalecidas.
- No declarar cobertura real de integración hasta ejecutar en el ambiente de demostración.
