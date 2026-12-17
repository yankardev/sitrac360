param(
 [ValidateSet('Base','Operaciones','Completo')][string]$Perfil='Base',
 [switch]$OmitirCompilacion,
 [ValidateRange(30,600)][int]$TiempoEsperaSegundos=180
)
$ErrorActionPreference='Stop'
$root=(Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$state=Join-Path $root '.sitrac-local'
New-Item -ItemType Directory -Path $state -Force | Out-Null
# PowerShell 5.1 trata la salida de "java -version" (stderr) como un error
# cuando ErrorActionPreference es Stop. Validar la version sin ejecutar java.
# Respeta JAVA_HOME si es JDK 21 y busca instalaciones habituales en otras PCs.
$javaCommand = Get-Command java.exe -ErrorAction SilentlyContinue
$javaFromPath = if ($javaCommand) { Split-Path (Split-Path $javaCommand.Source -Parent) -Parent }
$vendorDirs = @('Java','Eclipse Adoptium','Microsoft','Amazon Corretto','Zulu','BellSoft','IBM','Semeru') |
    ForEach-Object { Join-Path $env:ProgramFiles $_ }
$installedJdks = @(Get-ChildItem -Path $vendorDirs -Directory -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -match '21' } | ForEach-Object { $_.FullName })
$jdkCandidates = @($env:JAVA_HOME, $javaFromPath) + $installedJdks
$jdkCandidates = $jdkCandidates | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | Select-Object -Unique
$jdk21 = $null
foreach ($candidate in $jdkCandidates) {
    $javaExe = Join-Path $candidate 'bin\java.exe'
    $releaseFile = Join-Path $candidate 'release'
    if ((Test-Path $javaExe) -and (Test-Path $releaseFile)) {
        $versionLine = Get-Content $releaseFile | Where-Object { $_ -match '^JAVA_VERSION="21(\.|")' } | Select-Object -First 1
        if ($versionLine) { $jdk21 = $candidate; break }
    }
}
if (-not $jdk21) {
    throw 'No se encontro JDK 21. Configure JAVA_HOME con la ruta de JDK 21 y verifique el archivo release.'
}
$env:JAVA_HOME = $jdk21
$java = Join-Path $jdk21 'bin\java.exe'
$env:Path = (Join-Path $jdk21 'bin') + ';' + $env:Path
Write-Host "JDK 21 seleccionado: $env:JAVA_HOME"
# Las claves se solicitan solo si faltan, y pasan a los procesos Java por entorno.
# No se imprimen ni se escriben en archivos.
function Leer-Clave([string]$Mensaje) {
    $secure = Read-Host $Mensaje -AsSecureString
    if ($secure.Length -eq 0) { throw 'La clave no puede estar vacia. Configure una clave local y vuelva a ejecutar.' }
    $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
    try { return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) }
    finally {
      [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
      $secure.Dispose()
    }
}
if ([string]::IsNullOrWhiteSpace($env:MYSQL_USER)) {
    $usuario = Read-Host 'Usuario MySQL [root]'
    $env:MYSQL_USER = if ([string]::IsNullOrWhiteSpace($usuario)) { 'root' } else { $usuario.Trim() }
}
if ([string]::IsNullOrEmpty($env:MYSQL_PASSWORD)) {
    $env:MYSQL_PASSWORD = Leer-Clave 'Clave de MySQL (no se muestra ni se guarda)'
}
function PuertoActivo([int]$puerto) {
  $tcp=New-Object Net.Sockets.TcpClient
  try {$task=$tcp.ConnectAsync('127.0.0.1',$puerto);return ($task.Wait(700) -and $tcp.Connected)}
  catch {return $false} finally {$tcp.Close()}
}
if (-not (PuertoActivo 3306)) {throw 'MySQL no responde en localhost:3306.'}
$base=@(
 @{Name='eureka-server';Port=8761},
 @{Name='auth-service';Port=8081},
 @{Name='cliente-service';Port=8082},
 @{Name='pedido-service';Port=8083}
)
$operaciones=@(
 @{Name='conductor-service';Port=8084},
 @{Name='flota-service';Port=8085},
 @{Name='programacion-service';Port=8086},
 @{Name='viaje-service';Port=8087}
)
$completo=@(
 @{Name='combustible-service';Port=8090},
 @{Name='notification-service';Port=8091}
)
$modules=@($base)
if($Perfil -in @('Operaciones','Completo')){$modules+=$operaciones}
if($Perfil -eq 'Completo'){$modules+=$completo}
$modules+=@(@{Name='api-gateway';Port=8080})
if($Perfil -in @('Operaciones','Completo')){
 if (-not (PuertoActivo 5672)) { throw 'RabbitMQ no responde en localhost:5672.' }
 if ([string]::IsNullOrWhiteSpace($env:SPRING_RABBITMQ_USERNAME)) {
   if ([string]::IsNullOrWhiteSpace($env:RABBITMQ_USER)) {
      $rabbitUser = Read-Host 'Usuario RabbitMQ [sitrac]'
      $env:RABBITMQ_USER = if ([string]::IsNullOrWhiteSpace($rabbitUser)) { 'sitrac' } else { $rabbitUser.Trim() }
   }
   $env:SPRING_RABBITMQ_USERNAME = $env:RABBITMQ_USER
 }
 if ([string]::IsNullOrEmpty($env:SPRING_RABBITMQ_PASSWORD)) {
   if ([string]::IsNullOrEmpty($env:RABBITMQ_PASSWORD)) {
      $env:RABBITMQ_PASSWORD = Leer-Clave 'Clave de RabbitMQ (no se muestra ni se guarda)'
   }
   $env:SPRING_RABBITMQ_PASSWORD = $env:RABBITMQ_PASSWORD
 }
}
function Esperar-Salud($Modulo, $Proceso = $null) {
 $limite = (Get-Date).AddSeconds($TiempoEsperaSegundos)
 $uri = "http://127.0.0.1:$($Modulo.Port)/actuator/health"
 $noEncontrado=0
 do {
   if ($Proceso -and $Proceso.HasExited) {
     throw ("{0} termino con codigo {1}. Revise {2} y {3}; si aparece Access denied, compruebe las credenciales de MySQL/RabbitMQ." -f $Modulo.Name,$Proceso.ExitCode,(Join-Path $state ($Modulo.Name+'.log')),(Join-Path $state ($Modulo.Name+'.err.log')))
   }
   try {
     $health = Invoke-RestMethod -Uri $uri -TimeoutSec 3 -ErrorAction Stop
     if ($health.status -eq 'UP') {
       Write-Host ("SALUD UP: {0} :{1}" -f $Modulo.Name,$Modulo.Port) -ForegroundColor Green
       return
     }
   } catch {
     if ($_.Exception.Response -and [int]$_.Exception.Response.StatusCode -eq 404) {
       $noEncontrado++
     } else { $noEncontrado=0 }
   }
   if ($noEncontrado -ge 3) {
     throw ("{0} responde HTTP 404 en /actuator/health. Detenga la instancia anterior, recompile con clean package y vuelva a iniciar; no se considera saludable." -f $Modulo.Name)
   }
   Start-Sleep -Seconds 2
 } while ((Get-Date) -lt $limite)
 throw ("{0} no alcanzo salud UP en {1}s. Revise sus logs y que este ejecutando la version actual del proyecto." -f $Modulo.Name,$TiempoEsperaSegundos)
}
if(-not $OmitirCompilacion){
 # Windows puede bloquear un JAR cuando Java lo tiene abierto.
 # Reconstruir desde cero solo los modulos cuyos puertos NO estan escuchando.
 # package sin clean puede reutilizar un JAR empaquetado antes de cambiar dependencias.
 $pending = @($modules | Where-Object { -not (PuertoActivo $_.Port) })
 if ($pending.Count -gt 0) {
   Push-Location $root
   try {
     $names=($pending|ForEach-Object{$_.Name}) -join ','
     Write-Host ("Recompilando desde cero modulos sin proceso activo: {0}" -f $names)
     & (Join-Path $root 'mvnw.cmd') -pl $names -am -DskipTests clean package
     if($LASTEXITCODE -ne 0){throw 'La compilacion Maven fallo.'}
   }finally{Pop-Location}
 } else {
   Write-Host 'No hay modulos pendientes: se omite Maven para evitar bloquear JAR en ejecucion.'
 }
 Write-Host 'AVISO: un servicio ya iniciado conserva su configuracion anterior; reinicielo individualmente si cambio application.properties o variables de entorno.'
}
# Mantener los procesos que ya fueron iniciados por este script.
# El cambio Base -> Operaciones -> Completo NO debe perder el registro
# de los PID existentes, porque Stop-SITRAC360.ps1 lo necesita.
$pidFile = Join-Path $state 'procesos.csv'
$tracked = @()
if (Test-Path $pidFile) {
  foreach ($item in (Import-Csv $pidFile)) {
    $existing = Get-CimInstance Win32_Process -Filter "ProcessId=$($item.Pid)" -ErrorAction SilentlyContinue
    if ($existing -and $existing.CommandLine -and
        $existing.CommandLine.Contains([string]$item.Jar)) {
      $tracked += [pscustomobject]@{
        Name = $item.Name
        Pid = [int]$item.Pid
        Jar = $item.Jar
        Port = [int]$item.Port
      }
    }
  }
}
# Validar el artefacto real, incluso cuando se solicita -OmitirCompilacion.
Add-Type -AssemblyName System.IO.Compression.FileSystem
function Verificar-ActuatorJar([string]$RutaJar) {
 $zip=[System.IO.Compression.ZipFile]::OpenRead($RutaJar)
 try {
   $present=@($zip.Entries | Where-Object { $_.FullName -match '^BOOT-INF/lib/spring-boot-actuator-[0-9].*\.jar
  if (PuertoActivo $module.Port) {
    $listener = Get-NetTCPConnection -LocalPort $module.Port -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $listener) {
      throw ("Puerto {0} ocupado sin proceso identificado para {1}." -f $module.Port,$module.Name)
    }
    $ownerPid = [int]$listener.OwningProcess
    $owner = Get-CimInstance Win32_Process -Filter "ProcessId=$ownerPid" -ErrorAction SilentlyContinue
    $trackedOwner = @($tracked | Where-Object {
      $_.Name -eq $module.Name -and [int]$_.Port -eq [int]$module.Port -and [int]$_.Pid -eq $ownerPid
    }).Count -gt 0
    $jarDirectory = Join-Path (Join-Path $root $module.Name) 'target'
    $javaOwner = $false
    if ($owner -and $owner.Name -in @('java.exe','javaw.exe')) {
      $javaOwner = ([string]$owner.CommandLine).Contains($jarDirectory)
    }
    if ($trackedOwner -or $javaOwner) {
      Write-Warning ("Puerto {0} atendido por {1} (PID {2}); se omite inicio duplicado." -f $module.Port,$module.Name,$ownerPid)
      Esperar-Salud $module
      continue
    }
    $ownerName = if ($owner) { $owner.Name } else { 'proceso desconocido' }
    throw ("CONFLICTO: puerto {0} de {1} ocupado por {2} PID {3}. Revise ese servicio antes de iniciar SITRAC." -f $module.Port,$module.Name,$ownerName,$ownerPid)
  }
  $target=Join-Path (Join-Path $root $module.Name) 'target'
  $jar=Get-ChildItem $target -Filter '*.jar' -File -ErrorAction SilentlyContinue |
       Where-Object{$_.Name -notlike '*-sources.jar'} |
       Sort-Object LastWriteTime -Descending | Select-Object -First 1
  if(-not $jar){throw "JAR no encontrado para $($module.Name)."}
  Verificar-ActuatorJar $jar.FullName
  $p=Start-Process -FilePath $java -ArgumentList @('-jar',('"'+$jar.FullName+'"')) -WorkingDirectory $root -PassThru -RedirectStandardOutput (Join-Path $state ($module.Name+'.log')) -RedirectStandardError (Join-Path $state ($module.Name+'.err.log'))
  $tracked = @($tracked | Where-Object { $_.Name -ne $module.Name })
  $tracked += [pscustomobject]@{Name=$module.Name;Pid=$p.Id;Jar=$jar.FullName;Port=$module.Port}
  Write-Host ("Iniciado {0} PID {1}" -f $module.Name,$p.Id)
  # Registrar inmediatamente el PID, incluso si un servicio posterior falla.
  $tracked | Export-Csv $pidFile -NoTypeInformation -Encoding UTF8
  Esperar-Salud $module $p
}
$tracked | Export-Csv $pidFile -NoTypeInformation -Encoding UTF8
Write-Host ("Procesos SITRAC registrados: {0}" -f $tracked.Count)
Write-Host "Servicios seleccionados con salud UP. Revisar Eureka, logs en $state y ejecutar scripts\windows\Test-SITRAC360.ps1 -Perfil $Perfil."
Write-Host 'Para Angular: cd sitrac-frontend; npm ci; npm start'
 }).Count -gt 0
   if (-not $present) { throw "El JAR no contiene Actuator: $RutaJar. Recompile con clean package antes de iniciar." }
 } finally { $zip.Dispose() }
}
foreach($module in $modules){
  if (PuertoActivo $module.Port) {
    $listener = Get-NetTCPConnection -LocalPort $module.Port -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $listener) {
      throw ("Puerto {0} ocupado sin proceso identificado para {1}." -f $module.Port,$module.Name)
    }
    $ownerPid = [int]$listener.OwningProcess
    $owner = Get-CimInstance Win32_Process -Filter "ProcessId=$ownerPid" -ErrorAction SilentlyContinue
    $trackedOwner = @($tracked | Where-Object {
      $_.Name -eq $module.Name -and [int]$_.Port -eq [int]$module.Port -and [int]$_.Pid -eq $ownerPid
    }).Count -gt 0
    $jarDirectory = Join-Path (Join-Path $root $module.Name) 'target'
    $javaOwner = $false
    if ($owner -and $owner.Name -in @('java.exe','javaw.exe')) {
      $javaOwner = ([string]$owner.CommandLine).Contains($jarDirectory)
    }
    if ($trackedOwner -or $javaOwner) {
      Write-Warning ("Puerto {0} atendido por {1} (PID {2}); se omite inicio duplicado." -f $module.Port,$module.Name,$ownerPid)
      Esperar-Salud $module
      continue
    }
    $ownerName = if ($owner) { $owner.Name } else { 'proceso desconocido' }
    throw ("CONFLICTO: puerto {0} de {1} ocupado por {2} PID {3}. Revise ese servicio antes de iniciar SITRAC." -f $module.Port,$module.Name,$ownerName,$ownerPid)
  }
  $target=Join-Path (Join-Path $root $module.Name) 'target'
  $jar=Get-ChildItem $target -Filter '*.jar' -File -ErrorAction SilentlyContinue |
       Where-Object{$_.Name -notlike '*-sources.jar'} |
       Sort-Object LastWriteTime -Descending | Select-Object -First 1
  if(-not $jar){throw "JAR no encontrado para $($module.Name)."}
  $p=Start-Process -FilePath $java -ArgumentList @('-jar',('"'+$jar.FullName+'"')) -WorkingDirectory $root -PassThru -RedirectStandardOutput (Join-Path $state ($module.Name+'.log')) -RedirectStandardError (Join-Path $state ($module.Name+'.err.log'))
  $tracked = @($tracked | Where-Object { $_.Name -ne $module.Name })
  $tracked += [pscustomobject]@{Name=$module.Name;Pid=$p.Id;Jar=$jar.FullName;Port=$module.Port}
  Write-Host ("Iniciado {0} PID {1}" -f $module.Name,$p.Id)
  # Registrar inmediatamente el PID, incluso si un servicio posterior falla.
  $tracked | Export-Csv $pidFile -NoTypeInformation -Encoding UTF8
  Esperar-Salud $module $p
}
$tracked | Export-Csv $pidFile -NoTypeInformation -Encoding UTF8
Write-Host ("Procesos SITRAC registrados: {0}" -f $tracked.Count)
Write-Host "Servicios seleccionados con salud UP. Revisar Eureka, logs en $state y ejecutar scripts\windows\Test-SITRAC360.ps1 -Perfil $Perfil."
Write-Host 'Para Angular: cd sitrac-frontend; npm ci; npm start'
