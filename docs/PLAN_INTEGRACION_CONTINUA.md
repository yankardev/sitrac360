# SITRAC 360 — Plan de Integración Continua (CI)

**Curso:** Proyecto Integrador, Cibertec VI ciclo · **Fecha de revisión:** 16/12/2026.

## Objetivo
Validar automáticamente los incrementos de backend, frontend, infraestructura y scripts Windows antes de integrarlos a `master`, detectar regresiones y conservar resultados reproducibles.

## Repositorio, estrategia y responsables
- Repositorio: https://github.com/yankardev/sitrac360 (rama principal `master`).
- Desarrollo recomendado: una rama por mejora o corrección (`feature/*`, `fix/*`), Pull Request contra `master` y revisión del equipo.
- El integrador del cambio debe confirmar CI exitoso, revisión de código y documentación en Jira. No se atribuye revisión humana si solo se verificó CI.
- Frecuencia: workflow en `push` a `master` y `pull_request` hacia `master`; ejecución manual por `workflow_dispatch`.
- Política: no usar `push --force` en `master`; nunca subir claves de MySQL, RabbitMQ, IBM o SMTP.

## Pipeline implementado en `.github/workflows/ci-spring-cloud.yml`

| Fase / job | Herramienta | Comando o validación | Evidencia |
|---|---|---|---|
| Backend | Temurin JDK 21, Maven | `mvn -B verify` | estado del job y XML `**/target/surefire-reports/*.xml` |
| Infraestructura | Docker CLI en runner CI | `docker compose config -q` | fallo si Compose inválido; NO levanta servicios |
| Frontend | Node.js 24, npm | `npm ci` + `npm run build` | compilación Angular de producción |
| PowerShell | Windows runner | análisis sintáctico de `scripts/windows/*.ps1` | mensajes `OK` por archivo |

**Criterio de aprobación:** todos los jobs en estado `success`; un error impide cerrar una revisión técnica, aunque la rama local compile. El workflow **no contiene** una prueba end-to-end real de MySQL/RabbitMQ/IBM.

## Pruebas complementarias manuales
1. Iniciar perfil Completo con `Start-SITRAC360.ps1 -Perfil Completo`.
2. Comprobar puertos; ejecutar cinco GET HTTP por Gateway.
3. Registrar pedido y programación; comprobar solicitud combustible y registro de eventos.
4. Iniciar/finalizar viaje, contrastar estados y liberar recursos.
5. Verificar chat IBM desde Angular y capturar error o respuesta real.
6. Ejecutar caso negativo E2E y capturar respuesta esperada/observada.

## Seguridad de CI
- Usar secretos cifrados de GitHub Actions para cualquier integración que requiera credenciales. Este pipeline local actual no debe necesitar contraseñas.
- No incluir archivos `.env`, contraseñas, capturas de claves ni variables secretas en comentarios Jira o documentación.
- Evitar divulgar datos reales de clientes, empleados o rutas comerciales en evidencias públicas.

## Gestión de fallos y correcciones reales
- Error `repackage` de JAR por proceso Java abierto en Windows: corregido por PR #10.
- Mensaje incorrecto al cargar un widget de IBM sin autenticar: corregido en PR #15.
- Localización interfaz IBM: PR #16, requiere confirmación visual de idioma en el navegador.

## Informes al cierre de Sprint
Registrar por cada modificación: ID Jira, objetivo, rama/PR, commit, fecha real, comandos ejecutados, casos OK/FALLA, captura/log, impedimento y acción correctiva. No asumir retrospectivamente que todos los sprints ocurrieron si el tablero conserva estado `future`.

## Indicadores de calidad
- Ejecuciones CI exitosas / total ejecutadas en el período.
- Casos unitarios aprobados / ejecutados.
- Casos E2E aprobados / ejecutados (**no** mezclar con unitarios).
- Incidencias abiertas por severidad y fecha de cierre.
- Cobertura de criterios de aceptación con evidencia.

**Última evidencia:** consultar https://github.com/yankardev/sitrac360/actions y registrar el run exacto de la rama `master` al momento de presentar.
