# Instalar y verificar SITRAC 360

[Inicio](../../README.md) · [Demostración con datos de ejemplo](../../database/GUIA_DATOS_EXPOSICION.md) · [Arquitectura](ARQUITECTURA.md)

## Primera ejecución con Docker

Necesitas Git y Docker con Compose v2 y contenedores Linux. En Windows puedes usar Docker Desktop. Las imágenes incluyen Java 21, Node.js 24, MySQL 8.4 y RabbitMQ. Mantén detenidas las instancias locales que ocupen los mismos puertos.

### 1. Descargar el proyecto

```bash
git clone https://github.com/yankardev/sitrac360.git
cd sitrac360
docker compose version
```

Si ya tienes el proyecto, abre una terminal en la carpeta que contiene `pom.xml` y `docker-compose.yml`. Ejecuta los comandos de Docker desde esa carpeta.

### 2. Arrancar los contenedores

```bash
docker compose config -q
docker compose up -d --build --wait --wait-timeout 420
docker compose ps
```

La primera compilación tarda varios minutos. El [archivo principal](../../docker-compose.yml) y los [ajustes de desarrollo](../../docker-compose.override.yml) se leen juntos. Con un volumen vacío, MySQL ejecuta los archivos en este orden.

| Orden | Archivo | Función |
| --- | --- | --- |
| 1 | [sitrac_demo_exposicion.sql](../../database/sitrac_demo_exposicion.sql) | Carga el conjunto de ejemplo, incluidos usuarios y operaciones. |
| 2 | [sitrac_alcance_final.sql](../../database/sitrac_alcance_final.sql) | Ajusta los roles, añade el correo del conductor y retira dos esquemas antiguos. |
| 3 | [sitrac_esquemas.sql](../../database/sitrac_esquemas.sql) | Crea los esquemas que falten. |

> [!WARNING]
> Usa la carga de demostración en un entorno desechable. Los dos primeros scripts contienen operaciones de borrado. Evita importarlos sobre una base con información que quieras conservar.

Las credenciales de ejemplo permiten probar el sistema localmente. Mantén `SITRAC_MAIL_ENABLED=false` mientras uses estos datos. Para una instalación independiente puedes copiar [.env.example](../../.env.example) a `.env` antes del primer arranque. Mantén las claves reales fuera de Git. Cambiar la contraseña de MySQL en `.env` no modifica la de un volumen ya inicializado.

### 3. Comprobar el acceso

| Qué revisar | Dirección en Docker | Qué esperar |
| --- | --- | --- |
| Aplicación | [localhost:4200](http://localhost:4200) | Formulario de inicio de sesión |
| Gateway | [localhost:8088/actuator/health](http://localhost:8088/actuator/health) | Estado `UP` |
| API de pedidos | [localhost:8088/api/pedidos](http://localhost:8088/api/pedidos) | Lista JSON al terminar el registro en Eureka |
| Eureka | [localhost:8761](http://localhost:8761) | Instancias registradas |
| RabbitMQ | [localhost:15672](http://localhost:15672) | Panel de administración. Usuario local `sitrac` y clave de ejemplo `sitracmq`. |

Abre la web con **localhost**. El Gateway admite `http://localhost:4200` como origen. Usar `127.0.0.1` en la barra del navegador puede producir un `403` al enviar el formulario.

En Windows también puedes verificar el entorno desde PowerShell.

```powershell
.\scripts\windows\Test-SITRAC360.ps1 -Perfil Completo -Modo Docker
```

Continúa con la [demostración del pedido 4](../../database/GUIA_DATOS_EXPOSICION.md).

### 4. Detener o reanudar

Para detener el entorno y conservar el volumen de MySQL, ejecuta `docker compose down`. Para volver a usar las imágenes compiladas, ejecuta lo siguiente.

```bash
docker compose up -d --no-build --wait --wait-timeout 420
```

Si solo cambiaste Angular, puedes reconstruir el frontend con `docker compose up -d --build --no-deps frontend`.

## Solucionar problemas

| Síntoma | Comprobación |
| --- | --- |
| Un puerto está ocupado | Revisa `docker compose ls -a` y `docker ps -a`. Se publican 4200, 5672, 15672, 3307, 8761, 8081 a 8088, 8090 y 8091. Detén únicamente el proceso que identifiques. |
| El Gateway devuelve `503` al arrancar | Comprueba el registro en Eureka y vuelve a consultar la API. Revisa `docker compose logs --tail=80 api-gateway eureka-server` si persiste. |
| MySQL rechaza el acceso | Comprueba qué volumen y credenciales corresponden a la instalación. Revisa `docker compose logs --tail=80 mysql`. |
| La programación existe pero falta su solicitud | Actualiza Combustible y consulta `docker compose logs --tail=80 programacion-service combustible-service rabbitmq`. Evita crear otra programación para el mismo pedido. |
| Cambiaron los datos de ejemplo | El volumen conserva las operaciones previas. Para una demo aparte, detén el entorno original y usa otro nombre de proyecto Compose. |

Para probar con un volumen independiente, elige un nombre de proyecto que todavía no aparezca en `docker compose ls -a` y `docker volume ls`. Mantén ese nombre en todos los comandos de la nueva instalación.

```bash
docker compose -p sitrac360-demo up -d --build --wait --wait-timeout 420
docker compose -p sitrac360-demo ps
```

Al terminar, usa `docker compose -p sitrac360-demo down`. El volumen del proyecto original se conserva.

## Comprobar el proyecto

Para ejecutar las pruebas de Java fuera de Docker, usa JDK 21 y el wrapper de Maven desde la raíz.

```bash
sh mvnw -B clean verify
```

En PowerShell, usa `.\mvnw.cmd -B clean verify`. Para compilar Angular localmente, usa Node.js 24.

```bash
cd sitrac-frontend
npm ci
npm run build
```

La [integración continua](../../.github/workflows/ci-spring-cloud.yml) compila el backend y Angular, verifica Actuator, comprueba la configuración de Compose, valida la sintaxis de PowerShell y prueba el proxy de Nginx con una API simulada. El arranque completo de Compose es opcional en ese flujo.

| Pruebas de Java | Casos | Ejemplos de cobertura |
| --- | ---: | --- |
| [PedidoServiceTest](../../pedido-service/src/test/java/com/yankardev/sitrac/pedido/application/service/PedidoServiceTest.java) | 10 | Origen y destino distintos, tonelaje y cambios de estado. |
| [ProgramacionServiceTest](../../programacion-service/src/test/java/com/yankardev/sitrac/programacion/application/service/ProgramacionServiceTest.java) | 9 | Doble asignación, licencia vencida, fecha y capacidad del tracto. |
| [ConstanciaPdfServiceTest](../../notification-service/src/test/java/com/yankardev/sitrac/notificacion/service/ConstanciaPdfServiceTest.java) | 3 | Campos, caracteres especiales y estructura interna del PDF. |

En [GitHub Actions](https://github.com/yankardev/sitrac360/actions/workflows/ci-spring-cloud.yml), abre una ejecución para consultar los informes JUnit y el PDF de prueba con datos ficticios.

### Repetir el recorrido con capturas

En [Recorrido y capturas](https://github.com/yankardev/sitrac360/actions/workflows/capturas.yml), quienes tengan permisos para ejecutar flujos pueden seleccionar **Run workflow** en la rama `master`. El trabajo crea una instalación temporal, desactiva el correo y ejecuta dos recorridos.

| Herramienta | Datos de ejemplo | Qué comprueba |
| --- | --- | --- |
| [Playwright y la API](capturas.cjs) | Pedido 4, conductor 1, tracto 1 y bombona 1 | Inicio de sesión en Chrome, conflicto de asignación, autorización en pantalla, salida, cierre, recursos liberados y notificaciones simuladas. |
| [Newman](../postman/SITRAC_FINAL.postman_collection.json) | Pedido 10, conductor 4, tracto 5 y bombona 4 | Ejecuta la colección de Postman con otros recursos para que los dos casos sean independientes. |

La [ejecución de referencia](https://github.com/yankardev/sitrac360/actions/runs/52215146151) completó ambos casos. Newman ejecutó 25 solicitudes y 41 comprobaciones sin fallos.

El flujo guarda las imágenes en el artefacto `capturas-sitrac360` durante siete días. Para actualizar la guía, revisa primero que los datos sean de ejemplo y selecciona las imágenes que quieras incluir. La ejecución no modifica el repositorio.

## Otras formas de trabajar

- [Windows sin Docker](../MANUAL_WINDOWS_SIN_DOCKER.md) usa el Gateway en `8080` y MySQL en `3306`. Para desarrollo, [el proxy de Angular](../../sitrac-frontend/proxy.conf.json) envía `/api` al Gateway local. Inicia los módulos desde los scripts de Windows. El POM padre agrupa los módulos y carece de clase principal.
- [Preparar otra computadora](../COMO_CONTINUAR_EN_OTRA_PC.md) explica cómo trasladar el entorno. Clonar el repositorio solo recupera los archivos versionados.
- **Correo opcional.** Para una prueba de envío controlada, sustituye todos los destinatarios por buzones de prueba propios y configura `MAIL_HOST`, `MAIL_PORT`, `MAIL_USERNAME`, `MAIL_PASSWORD` y `MAIL_FROM` fuera del repositorio. El envío solo se activa con `SITRAC_MAIL_ENABLED=true`.
- [IBM watsonx Orchestrate](../IBM_WATSONX_ORCHESTRATE_INTEGRACION.md) documenta la integración opcional del asistente. El recorrido de transporte funciona sin interactuar con el chat.
