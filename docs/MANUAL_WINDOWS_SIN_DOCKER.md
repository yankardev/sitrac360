# SITRAC 360 — Instalación y ejecución en Windows sin Docker

## Requisitos
- Windows 10/11, PowerShell 5.1 o superior, Git y JDK 21. Maven Wrapper incluido.
- Node 24 y npm para Angular 22.
- MySQL 8.4 local en `localhost:3306` y RabbitMQ local en `localhost:5672` para Operaciones/Completo.
- Puertos libres: 8080–8087, 8090–8091, 8761 y 4200.
- No ejecutar simultaneamente el stack Docker y el modo local.

## Preparar una PC nueva
1. Clona el repositorio y entra en la raiz, donde estan `pom.xml` y `mvnw.cmd`.
2. Instala JDK 21. El script busca instalaciones habituales y respeta `JAVA_HOME` si apunta a JDK 21.
3. Confirma que MySQL y RabbitMQ esten iniciados:
   ```powershell
   Get-Service *mysql*,*rabbit* | Select-Object Name,Status
   Test-NetConnection localhost -Port 3306
   Test-NetConnection localhost -Port 5672
   ```
4. Con un usuario administrador de MySQL, ejecuta `database/sitrac_esquemas.sql` para crear las nueve bases sin eliminar datos. El usuario de aplicacion necesita permisos sobre sus tablas para las operaciones y el esquema JPA del entorno de demo. No uses bases productivas.
5. Crea o valida un usuario de RabbitMQ con permisos sobre el virtual host `/`. Usa las claves de esa PC, no las de otra instalacion.

## Arranque integrado
Ejecuta desde la raiz, sin iniciar Maven modulo por modulo:
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\windows\Start-SITRAC360.ps1 -Perfil Completo
```
El script solicita usuario y clave MySQL/RabbitMQ cuando falten. La clave no aparece en pantalla ni se guarda; se transmite a todos los procesos Java mediante variables de entorno. Si ya estan definidas, las reutiliza. No hay que abrir once terminales.

Si una credencial anterior es incorrecta, borra las variables de la sesion antes de ejecutar de nuevo (los servicios previamente iniciados deben reiniciarse para tomar la nueva configuracion):
```powershell
Remove-Item Env:MYSQL_USER,Env:MYSQL_PASSWORD,Env:SPRING_RABBITMQ_USERNAME,Env:SPRING_RABBITMQ_PASSWORD,Env:RABBITMQ_USER,Env:RABBITMQ_PASSWORD -ErrorAction SilentlyContinue
```

El script ejecuta clean package solo para los modulos pendientes, verifica que el JAR contenga Actuator, registra sus PID y espera salud HTTP UP de cada uno. Los logs y el registro de procesos estan en `.sitrac-local/`, excluida de Git.
`-Perfil Base` inicia Eureka, Auth, Clientes, Pedidos y Gateway; `Operaciones` añade conductores, flota, programacion y viajes; `Completo` añade combustible y notificaciones.
Si venias usando versiones anteriores, detén solo los procesos SITRAC previos antes del nuevo arranque. No cierres procesos desconocidos ni bases compartidas.

## Frontend y verificacion
En otra terminal:
```powershell
cd sitrac-frontend
npm ci
npm start
```
Abre http://localhost:4200.

Desde la raiz:
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\windows\Test-SITRAC360.ps1 -Perfil Completo -IncluirFrontend
```
Esperado: TCP OK, salud HTTP UP para Spring/Angular, registro Eureka UP en los clientes. El CSV se guarda en `.sitrac-local/evidencia-puertos.csv` (MySQL y RabbitMQ se comprueban por TCP; los indicadores Spring verifican sus dependencias cuando estan habilitados).

## Detener solo los procesos registrados
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\windows\Stop-SITRAC360.ps1
```

## Diagnostico
- `Access denied ... (using password: NO)`: faltaba la variable de contraseña; usa el script integrado.
- `Access denied ... (using password: YES)`: comprueba usuario, clave y permisos MySQL.
- `Unable to determine Dialect`: revisa antes el error JDBC; no cambies el dialecto a ciegas.
- Puerto ocupado: detén unicamente el servicio SITRAC anterior o el conflicto autorizado.
- HTTP 404 en /actuator/health: detén los procesos SITRAC anteriores, ejecuta nuevamente el arranque (sin -OmitirCompilacion) para reconstruir los JAR y verifica la salud.
- Salud HTTP DOWN o fallo de arranque: consulta `.sitrac-local/<servicio>.log` y `<servicio>.err.log`.

El arranque no equivale a una prueba funcional. Valida login, clientes, pedidos, conductores/flota, programacion, combustible, viajes, constancia y notificaciones con datos ficticios.
