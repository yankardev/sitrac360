# SITRAC 360 — Registro de pruebas reales y evidencia reproducible
**Corte de evidencias: 16/12/2026, horario Perú.** El presente registro proviene de ejecuciones y capturas compartidas por el equipo. No describe pruebas aún no realizadas ni se presenta como automatización de Jira.

| ID | Fecha/hora observada | Escenario / datos de entrada | Resultado esperado | Resultado observado | Estado y fuente |
|---|---|---|---|---|---|
| E2E-01 | 16/12 01:42 | Ejecutar `Start-SITRAC360.ps1 -Perfil Completo` y `Test-SITRAC360.ps1` | 13 puertos activos | 13/13 OK: MySQL, RabbitMQ y 11 puertos Java | **PASS** · consola Windows |
| E2E-02 | 16/12 antes de 01:54 | 5 GET por `localhost:8080` | Todas HTTP 200 | Programaciones, Viajes, Solicitudes, Abastecimientos, Notificaciones: HTTP 200 | **PASS** · consola |
| E2E-03 | 16/12 ~01:51 | Abrir Dashboard | Datos combinados de servicios | 9 pedidos activos, 1 viaje en curso, 5 unidades disponibles, 1 mantenimiento, sin aviso de caída | **PASS** · pantalla |
| E2E-04 | 16/12 01:54:54 | Registrar `PROG-4` y publicar `PROGRAMACION_CREADA` | Solicitud para recursos asignados | Solicitud `SOL-1`, `programacionId=4`, `conductorId=1`, `tractoId=1` | **PASS** · GET JSON |
| E2E-05 | 16/12 01:55:44 | Confirmar SOL-1: Base Pacasmayo - Tanque 01, 50 galones, `COMBUSTIBLE DE PRUEBA` | `CONFIRMADA` persistida | JSON HTTP 200 con `estado=CONFIRMADA`, `cantidadGalones=50.000` | **PASS** · REST |
| E2E-06 | 16/12 01:55 y 01:56 | Evento `ABASTECIMIENTO_CONFIRMADO`, conductor sin email | Registrar evidencia del intento | 2 entradas `OMITIDA`, no se envió SMTP | **PASS** como omisión, no como email |
| E2E-07 | 16/12 02:09 | Registrar email de prueba y reintentar notificación | Crear comunicación en demo | Entrada `SIMULADA`, con destinatario de prueba | **PASS** · pantalla |
| E2E-08 | 16/12 02:21 | Finalizar `VIA-4` / `PROG-4` / `PED-4` | Finalizar entidades sincronizadas | GET /viajes/4 `FINALIZADO`; /programaciones/4 `FINALIZADA`; /pedidos/4 `FINALIZADO` | **PASS** · GET REST |
| E2E-09 | 16/12 tras 02:21 | Liberar conductor 1, tracto T1A-201, semirremolque S1A-301 | Disponibilidad en los tres recursos | conductor `True`, tracto `DISPONIBLE`, semirremolque `DISPONIBLE` | **PASS** · REST |
| E2E-10 | 16/12 02:21 | Consumir `VIAJE_FINALIZADO` | Comunicación al cliente, PDF de constancia | 1 registro `SIMULADA` para VIA-4/PED-4 con `tieneAdjunto=true`/etiqueta «PDF generado» en pantalla | **PARCIAL:** no se verificó archivo PDF descargado; no SMTP |
| IBM-01 | 16/12 | Desplegar agente watsonx Orchestrate Live | Agente disponible | Panel con indicador Live; script oficial integrado | **PASS** · IBM |
| IBM-02 | 16/12 | Abrir widget en Angular `/asistente` | Chat visible | Botón flotante, inicialmente error de autenticación | **PASS** carga UI; auth falló inicialmente |
| IBM-03 | 16/12 | Revisar `Settings → Embed Security` | Permitir demo informativa | Con Security On y sin llave pública el chat falló; tras ajuste temporal apareció chat | **PASS** demo; seguridad anónima temporal |
| IBM-04 | 16/12 ~06:09 | Preguntar «¿Dónde se encuentra actualmente el tracto T1A-201?» | No inventar ubicación | Responde que no conoce GPS en vivo, **pero erró al sugerir que Flota/Viajes muestran posición GPS** | **PARCIAL** · corregir instrucciones, reversionar y revalidar |
| IBM-05 | 16/12 | Chat integrado en español | Interfaz española | Respuestas del agente en español; bienvenida y prompts aparecieron en inglés; PR #16 añade localización | **PENDIENTE** de validación UI después de PR |
| IBM-06 | 16/12 | Exportar skill JSON | Archivo auténtico de IBM | No se recibió archivo exportado; solo JSON público de integración | **BLOQUEADO** |
| NEG-01 | Pendiente | Pedido con 0 toneladas/origen=destino | HTTP 4xx y sin registro | Hay tests JUnit, **falta prueba E2E con captura** | **PENDIENTE E2E** |
| NEG-02 | Pendiente | Conductor ocupado / licencia vencida | Programación rechazada | Hay tests Mockito, **falta ejecución E2E** | **PENDIENTE E2E** |

### Pruebas automatizadas
En `master`, GitHub Actions ejecuta Maven `verify`, `npm ci` y `npm run build`, `docker compose config -q` y sintaxis PowerShell. Última revisión previa al corte: https://github.com/yankardev/sitrac360/actions (comprobar último run al presentar). Hay 19 pruebas JUnit/Mockito documentadas: diez pedidos y nueve programación.

### Limitaciones
- Lo anterior se realizó en la PC original; un clon de GitHub **no contiene** la misma base MySQL.
- Estado demo no significa correo enviado; `SIMULADA` y `OMITIDA` no equivalen a `ENVIADA`.
- Evidencia de «constancia PDF generada» significa producción del PDF en memoria, no descarga ni correo SMTP.
- Capturas y salidas de consola requieren anexarse al informe; no están automáticamente adjuntas a este Markdown.
- Las pruebas IBM utilizan un agente de **Agent Builder**; el JSON del skill tradicional sigue pendiente.

### Enlaces
- Código y manuales: https://github.com/yankardev/sitrac360
- Issues de integración: https://sitrac360.atlassian.net/browse/SITRAC-29
- Watson académico: https://sitrac360.atlassian.net/browse/SITRAC-34
