# SITRAC 360 — Sistema Integral de Transporte de Carga

SITRAC 360 es una evolución del sistema SITRAC original. Es una aplicación web para apoyar la gestión de servicios de transporte de carga pesada, desde el registro del pedido hasta la finalización del viaje. La solución reduce verificaciones repetitivas, controla la asignación de recursos, coordina el abastecimiento de combustible y automatiza comunicaciones al conductor y al cliente.

## Arquitectura

La solución utiliza:

- **Angular** para la interfaz web.
- **Java 21 + Spring Boot** para los microservicios.
- **API Gateway** como punto de entrada.
- **Eureka Server** para registro y descubrimiento.
- **OpenFeign** para consultas síncronas en la programación.
- **RabbitMQ** para eventos asíncronos.
- **Spring Data JPA + MySQL** para persistencia.
- **Spring Security + BCrypt** para autenticación y protección de contraseñas.
- **Docker Compose** para ejecutar el entorno integrado.

## Microservicios funcionales

| Microservicio | Puerto | Responsabilidad |
|---|---:|---|
| auth-service | 8081 | Usuarios, roles e inicio de sesión |
| cliente-service | 8082 | Clientes |
| pedido-service | 8083 | Solicitudes de transporte |
| conductor-service | 8084 | Conductores, licencias y disponibilidad |
| flota-service | 8085 | Tractos y semirremolques |
| programacion-service | 8086 | Validación y asignación de recursos |
| viaje-service | 8087 | Ejecución y cierre del viaje |
| combustible-service | 8090 | Solicitudes y registros de abastecimiento |
| notification-service | 8091 | Correos y constancia final |

Componentes de infraestructura:

| Componente | Puerto |
|---|---:|
| API Gateway | 8080 local / 8088 host Docker (8080 contenedor) |
| Eureka Server | 8761 |
| RabbitMQ | 5672 |
| RabbitMQ Management | 15672 |
| MySQL | 3307 host / 3306 contenedor |
| Angular | 4200 |

## Flujo operativo principal

```text
Cliente / Pedido
      ↓
Operaciones programa el servicio
      ↓
programacion-service
      ├─ valida pedido
      ├─ valida conductor y licencia
      └─ valida tracto, semirremolque y capacidad
      ↓
PROGRAMACION_CREADA
      ↓ RabbitMQ
combustible-service
      ↓
Solicitud de abastecimiento PENDIENTE
      ↓
Personal de Combustible confirma punto y galones
      ↓
ABASTECIMIENTO_CONFIRMADO
      ↓ RabbitMQ
notification-service
      ↓
Correo al conductor
      ↓
Viaje PROGRAMADO → EN_VIAJE → FINALIZADO
      ↓ RabbitMQ
notification-service
      ↓
Correo + constancia PDF al cliente
```

## Programación y validaciones

`programacion-service` consulta mediante OpenFeign a:

- `pedido-service`: estado del pedido, carga y tonelaje;
- `conductor-service`: estado, disponibilidad y vigencia de licencia;
- `flota-service`: disponibilidad, capacidad y tipo de unidad.

Antes de confirmar una programación se valida que:

- el pedido pueda ser atendido;
- el conductor esté activo, disponible y con licencia vigente;
- tracto y semirremolque estén disponibles;
- la capacidad sea suficiente;
- el semirremolque sea compatible con la carga;
- conductor y unidades no estén en otra programación activa.

Compatibilidades principales:

| Tipo de carga | Semirremolque |
|---|---|
| Cal a granel | Bombona |
| Cemento en bolsa | Plataforma |
| Maquinaria | Cama baja |
| Carga ancha | Cama baja |
| Carga especial | Cama baja |

## Combustible y RabbitMQ

Al crear una programación, `programacion-service` publica el evento:

```text
programacion.creada / PROGRAMACION_CREADA
```

`combustible-service` lo consume desde la cola `sitrac.combustible` y crea una solicitud en estado `PENDIENTE` reutilizando la programación, conductor y tracto.

Endpoints principales:

```http
GET /api/combustible/solicitudes
PUT /api/combustible/solicitudes/{id}/confirmar
```

Al confirmar la solicitud se publica:

```text
combustible.abastecimiento.confirmado / ABASTECIMIENTO_CONFIRMADO
```

`notification-service` consume el evento y envía al conductor el punto de abastecimiento, cantidad autorizada y datos relacionados con la operación.

## Cierre del viaje y constancia

Los estados principales del viaje son:

```text
PROGRAMADO → EN_VIAJE → FINALIZADO
       └──────────────→ CANCELADO
```

Al finalizar:

1. `viaje-service` actualiza la operación mediante `programacion-service`.
2. Pedido y programación quedan finalizados.
3. Conductor, tracto y semirremolque vuelven a estar disponibles.
4. Se publica `VIAJE_FINALIZADO` en RabbitMQ.
5. `notification-service` obtiene la información del cliente.
6. Se genera una constancia PDF del servicio.
7. El cliente recibe el correo de finalización con el PDF adjunto.

## Roles

| Rol | Acceso principal |
|---|---|
| ADMIN | Gestión general y usuarios |
| OPERADOR | Clientes, pedidos, conductores, flota, programación y viajes |
| COMBUSTIBLE | Solicitudes y abastecimientos |
| SUPERVISOR | Consulta y supervisión operativa |

Conductores y clientes no necesitan ingresar a SITRAC; reciben las comunicaciones generadas por la operación.

## Credenciales de demostración

Al iniciar el sistema, `auth-service` crea estos usuarios si no existen:

| Rol | Usuario | Contraseña |
|---|---|---|
| ADMIN | `admin.sitrac` | `Admin123*` |
| OPERADOR | `operador.sitrac` | `Operador123*` |
| COMBUSTIBLE | `combustible.sitrac` | `Combustible123*` |
| SUPERVISOR | `supervisor.sitrac` | `Supervisor123*` |

## Ejecución con Docker

**Recomendado para una PC nueva:** basta con Git y Docker Desktop en modo contenedores Linux. Docker aporta Java 21, Node, MySQL y RabbitMQ; no necesitas instalarlos por separado.

Desde la raiz del repositorio, con Docker iniciado:

```bash
docker compose up -d --build --wait --wait-timeout 300
```

En una primera instalacion la descarga y compilacion pueden tardar varios minutos.
El frontend Docker se compila y sirve con Nginx, que dirige `/api/` al Gateway interno `api-gateway:8080` y sirve la configuracion publica de IBM. Si solo cambia Angular, actualiza con `docker compose up -d --build --no-deps frontend` sin reconstruir los microservicios.
Los servicios Java se comprueban por Actuator; MySQL ejecuta una consulta real y RabbitMQ verifica su estado.

**No mezcles el modo Docker con procesos Java/RabbitMQ locales.** Mantén libres 8081–8088, 8090–8091, 8761, 4200, 5672, 15672 y 3307. Docker publica el Gateway en 8088 para evitar el puerto habitual 8080 de Windows; su puerto interno permanece en 8080. Docker publica MySQL en 3307 para evitar ocupar el MySQL nativo (3306).

**Si existia otra instalacion:** los contenedores nuevos usan los nombres propios del proyecto Compose (por ejemplo, `sitrac360-mysql-1`), no nombres globales `sitrac-*`. Comprueba las instalaciones anteriores con `docker compose ls -a` y `docker ps -a`; detén únicamente los contenedores SITRAC antiguos que ocupen los puertos antes del arranque. No es necesario borrarlos ni eliminar volúmenes. Si se han construido las imágenes de esta versión, usa `docker compose up -d --no-build --wait --wait-timeout 300`. Para consultar un contenedor por servicio, usa `docker compose logs mysql` o `docker compose exec mysql ...`. El volumen de la base de datos pertenece al proyecto Compose; dos proyectos pueden tener datos diferentes. No se migran automáticamente los datos antiguos.

Para claves propias de una instalacion Docker nueva, copia `.env.example` a `.env` y sustituye los valores de ejemplo **antes del primer arranque**. El entorno integrado tiene valores exclusivamente de demostracion; no los uses en produccion. `.env` esta excluido de Git y de la imagen Docker. Conserva tus claves si ya existe un volumen MySQL: cambiar una variable no cambia la clave de una base inicializada.

En Windows también se puede ejecutar:

```powershell
.\run-all.bat
```

Verificar contenedores:

```bash
docker compose ps
```

En Windows, valida tambien HTTP, Eureka y frontend:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\windows\Test-SITRAC360.ps1 -Perfil Completo -Modo Docker
```

Accesos:

- SITRAC: `http://localhost:4200`
- API Gateway: `http://localhost:8088` (Docker; 8080 sin Docker)
- Eureka: `http://localhost:8761`
- RabbitMQ: `http://localhost:15672`

Credenciales RabbitMQ por defecto:

```text
usuario: sitrac
password: sitracmq
```

Detener el entorno:

```bash
docker compose down
```

**Advertencia:** solo si deseas borrar todos los datos del volumen Docker de demostracion y tienes un respaldo, puedes reconstruir la base desde cero:

```bash
docker compose down -v
docker compose up -d --build
```

## Correo real o modo demostración

Por defecto `notification-service` trabaja con:

```text
SITRAC_MAIL_ENABLED=false
```

En ese modo las notificaciones se registran en los logs sin requerir credenciales SMTP.

Para envío real se pueden definir:

```text
SITRAC_MAIL_ENABLED=true
MAIL_USERNAME=correo@dominio.com
MAIL_PASSWORD=clave-de-aplicacion
MAIL_FROM=correo@dominio.com
```

No se deben almacenar contraseñas reales en el repositorio.

## Validación automática

GitHub Actions ejecuta en cada cambio de la rama final:

- compilación Maven con Java 21;
- validación de `docker compose config`;
- `npm ci`;
- compilación de Angular.

El flujo se encuentra en `.github/workflows/ci-spring-cloud.yml`.

## Estructura relevante

```text
sitrac/
├── api-gateway/
├── eureka-server/
├── auth-service/
├── cliente-service/
├── pedido-service/
├── conductor-service/
├── flota-service/
├── programacion-service/
├── viaje-service/
├── combustible-service/
├── notification-service/
├── sitrac-frontend/
├── database/
├── docs/
├── docker-compose.yml
└── Dockerfile
```

**SITRAC 360 — Sistema Integral de Transporte de Carga**

## SITRAC 360: ampliaciones y revisión final (diciembre 2026)

El repositorio conserva los nombres internos originales `sitrac_*` para evitar romper la compatibilidad de bases y servicios. Los nombres de interfaz y documentación corresponden a **SITRAC 360**.

### Avances verificados

- 19 pruebas unitarias JUnit/Mockito: 10 de pedidos y 9 de programación.
- Reglas de negocio reforzadas: fechas futuras, capacidad registrada, disponibilidad de recursos y transiciones válidas de pedidos.
- GitHub Actions ejecuta `mvn -B verify`, compila Angular, valida Docker Compose y verifica sintaxis de scripts PowerShell.
- Los resultados XML JUnit quedan disponibles como artefacto `evidencia-junit` del workflow.
- Interfaz `/asistente` preparada para integrar IBM Watson; guía de orientación local independiente del servicio IBM.
- CSV de ejemplo con 36 frases de intención en `docs/watson/` para agilizar la carga de acciones en IBM.
- Manual, Release Plan y Plan de pruebas en `docs/`.

### Ejecución en Windows sin Docker

1. Instala Java **21**, Node 24, MySQL 8.4 y RabbitMQ; el Maven Wrapper ya esta incluido.
2. Asegura MySQL en `localhost:3306` y RabbitMQ en `localhost:5672`. Un administrador puede ejecutar `database/sitrac_esquemas.sql` para crear los esquemas sin borrar datos; el usuario de aplicacion necesita permisos sobre esas bases.
3. Abre PowerShell en la raiz del proyecto y ejecuta:
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\windows\Start-SITRAC360.ps1 -Perfil Completo
   ```
   El script reconstruye limpiamente los módulos pendientes (evita reutilizar JARs obsoletos), comprueba que contengan Actuator, detecta JDK 21 y solicita las credenciales que falten sin mostrarlas o escribirlas en el repositorio, las comparte con todos los procesos y espera a que cada servicio tenga salud UP. Si falla, revisa los logs en `.sitrac-local/`. Usa `-Perfil Base` o `-Perfil Operaciones` para iniciar solo un subconjunto.
4. En otra terminal, desde `sitrac-frontend` ejecuta `npm ci` y `npm start`. Abre `http://localhost:4200`.
5. Verifica: `powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\windows\Test-SITRAC360.ps1 -Perfil Completo -IncluirFrontend`.
6. Usa `Stop-SITRAC360.ps1` para detener solo los procesos registrados por el script. No ejecutes `spring-boot:run` sobre el POM padre: para un servicio individual usa `.\mvnw.cmd -pl combustible-service spring-boot:run` en una terminal con las variables correctas.

**Estado IBM (16/12/2026):** El agente SITRAC 360 está publicado en IBM watsonx Orchestrate y su chat se integra con Angular desde `sitrac-frontend/public/config/watson-orchestrate.json`. El archivo `watson-assistant.json` es la configuración legada y no se utiliza para la integración actual. El agente se probó conversando desde Angular, aunque faltan validar por completo la localización del chat a español y el entregable académico `action-skill.json` del antiguo Assistant Builder. **Nunca subir claves API privadas a Git.**

**Evidencias de la PC original (16/12/2026):** flujo integral de programación, combustible, viaje y eventos RabbitMQ probado, incluyendo 13/13 puertos y cinco GET HTTP 200. Chat IBM Live respondió desde Angular. Pendientes: negativas E2E, evaluación IBM y JSON académico, constancia de viaje real y revisión final de anexos. Un CI aprobado no certifica por sí mismo la integración completa.

Consulta la [guía de cierre y pruebas de aceptación](docs/CIERRE_ACEPTACION_Y_EVIDENCIAS.md).

Consulta:
- [Plan y trazabilidad de Sprints](docs/PLAN_SPRINTS_CIERRE.md)
- [Plan de pruebas](docs/PLAN_PRUEBAS_CIERRE.md)
- [Manual Windows sin Docker](docs/MANUAL_WINDOWS_SIN_DOCKER.md)
- [Acciones de Watson](docs/WATSON_CATALOGO_ACCIONES.md)


### Trabajo en otra computadora y colaboración del equipo

- **Repositorio oficial:** https://github.com/yankardev/sitrac360 (rama `master`, público).
- **Guía paso a paso de clonación, instalación, sincronización, respaldo de datos, RabbitMQ e IBM:** [Cómo continuar en otra PC](docs/COMO_CONTINUAR_EN_OTRA_PC.md).
- El código en GitHub no equivale a una copia de las bases MySQL locales ni a un respaldo de credenciales y configuraciones del servicio IBM Cloud.
