# SITRAC 360 | Recuperación de RabbitMQ local en Windows

## Error observado
Combustible y Notificaciones se cierran con AmqpAuthenticationException:
ACCESS_REFUSED - Login was refused using authentication mechanism PLAIN.
RabbitMQ en 5672 está operativo; rechaza las credenciales de los servicios.

## Configuración coherente
Programación, Combustible y Notificaciones usan ahora las variables:
- SPRING_RABBITMQ_HOST / SPRING_RABBITMQ_PORT (localhost:5672 por defecto).
- SPRING_RABBITMQ_USERNAME / SPRING_RABBITMQ_PASSWORD (cuenta de aplicación).
Las anteriores RABBITMQ_HOST, RABBITMQ_PORT, RABBITMQ_USER y RABBITMQ_PASSWORD se aceptan como alternativa.
No guardar contraseñas en Git ni compartirlas en capturas.

## 1. Localizar el administrador RabbitMQ
En PowerShell, preferiblemente como administrador:
```powershell
$ctl = (Get-Command rabbitmqctl.bat -ErrorAction SilentlyContinue).Source
if (-not $ctl) {
  $ctl = Get-ChildItem 'C:\Program Files\RabbitMQ Server' -Recurse -File -Filter rabbitmqctl.bat -ErrorAction SilentlyContinue |
      Sort-Object FullName -Descending | Select-Object -First 1 -ExpandProperty FullName
}
if (-not $ctl) { throw 'No se encontro rabbitmqctl.bat (carpeta sbin de RabbitMQ).' }
& $ctl list_users
& $ctl list_vhosts
```
Si la herramienta falla por Erlang cookie, consultar https://www.rabbitmq.com/docs/cli.

## 2. Crear usuario exclusivo para la demostración
Si el usuario sitrac360_app **no aparece** en list_users:
```powershell
& $ctl add_user sitrac360_app
# RabbitMQ solicita la contraseña interactivamente, no como argumento.
& $ctl set_permissions -p '/' sitrac360_app '.*' '.*' '.*'
& $ctl list_user_permissions sitrac360_app
```
No sobrescribir una cuenta existente ni modificar su contraseña sin autorización.
Los permisos .* son amplios: adecuados solo para laboratorio local, no para producción.

## 3. Pasar credenciales a Spring desde la misma terminal
```powershell
$env:SPRING_RABBITMQ_USERNAME = 'sitrac360_app'
$segura = Read-Host 'Repite la clave creada en RabbitMQ' -AsSecureString
$ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($segura)
try { $env:SPRING_RABBITMQ_PASSWORD = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) }
finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr); Remove-Variable segura -ErrorAction SilentlyContinue }
```
Si ya existe el usuario sitrac360_app, usa sus credenciales legítimas o crea un usuario distinto.
Tras integrar la corrección, ejecutar git pull origin master y compilar para incorporar los recursos actualizados:
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\windows\Start-SITRAC360.ps1 -Perfil Completo
powershell -ExecutionPolicy Bypass -File .\scripts\windows\Test-SITRAC360.ps1 -Perfil Completo
```
El arranque incremental conserva procesos activos. Para pruebas completas de publicación de mensajes, el proceso
Programación debe ejecutarse con la misma configuración de RabbitMQ.

## 4. Validar funcionalmente
- GET http://localhost:8080/api/combustible/solicitudes debe devolver HTTP 200.
- GET http://localhost:8080/api/notificaciones debe devolver HTTP 200.
- Las dos instancias deben permanecer UP en Eureka.
- Probar programación, solicitud, confirmación y notificación con eventos reales.
- Evidencias: logs, peticiones HTTP y capturas sin datos sensibles.

Documentación oficial: https://www.rabbitmq.com/docs/access-control
