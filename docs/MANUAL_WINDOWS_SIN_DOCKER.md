# SITRAC 360 — Instalación y ejecución en Windows sin Docker

## Requisitos
- Windows 10/11, IntelliJ IDEA, Java **21**, PowerShell 5.1, Maven Wrapper incluido.
- Node.js compatible con Angular 22 y NPM.
- Servidor MySQL local en `localhost:3306` y RabbitMQ local `localhost:5672` para perfil Operaciones/Completo.
- Puertos libres 8080–8087, 8090–8091 y 8761 según perfil.

## Primer inicio
1. Abra IntelliJ con la carpeta donde está `pom.xml`.
2. Configure `JAVA_HOME` hacia JDK 21 y JRE de Maven igual a JDK 21.
3. Compruebe los servicios Windows:
   ```powershell
   Get-Service *mysql*,*rabbit* | Select-Object Name,Status
   Test-NetConnection localhost -Port 3306
   Test-NetConnection localhost -Port 5672
   ```
4. Configure **en la terminal actual** el usuario de base de datos. **Nunca agregue contraseñas al repositorio ni las envíe en capturas**:
   ```powershell
   $env:MYSQL_USER = 'usuario_sitrac'
   $secure = Read-Host 'Contraseña de MySQL' -AsSecureString
   $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
   try { $env:MYSQL_PASSWORD = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) }
   finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr) }
   ```
5. Otorgue al usuario los permisos necesarios sobre las bases `sitrac_*` para **datos de demostración**, no una base productiva. `ddl-auto=update` solo es apropiado para el laboratorio; respalde antes de importar datos.
6. Abra PowerShell dentro del proyecto y ejecute:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\windows\Start-SITRAC360.ps1 -Perfil Base
   ```
7. Para probar programación agregue `-Perfil Operaciones`. Para combustible/notificaciones, `-Perfil Completo`.
8. Compruebe el estado:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\windows\Test-SITRAC360.ps1 -Perfil Base
   ```
9. Abra otra terminal: `cd sitrac-frontend; npm ci; npm start`. Visite `http://localhost:4200`.
10. Para detener **solo los procesos iniciados por el script**:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\windows\Stop-SITRAC360.ps1
   ```

## Precauciones
- **El arranque de servicios puede consumir recursos** aun sin Docker. Use `-Perfil Base` durante desarrollo; arranque módulos adicionales solo en la demostración.
- El script de puertos **no demuestra** que el login ni las API funcionen; valide peticiones reales desde navegador/Postman.
- Los logs y reportes se guardan en `.sitrac-local/` y se excluyen de Git.
- RabbitMQ debe tener las credenciales indicadas en `application.properties` (`SPRING_RABBITMQ_USERNAME` / `SPRING_RABBITMQ_PASSWORD` o variantes para notificación). Configure cuentas localmente; no suba contraseñas.
- Las credenciales de usuarios de ejemplo existentes en el código deben usarse **solo en entorno de evaluación**, nunca en despliegue público.

## Secuencia de demostración verificable
Login → clientes → pedidos (válido e inválido) → conductores/flota → programación → solicitud de combustible → estado del viaje → cierre y constancia → asistente IBM configurado. Adjuntar captura/HTTP/log por cada paso; si un servicio no funciona, registrar bloqueo sin inventar resultados.
