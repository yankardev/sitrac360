param(
 [ValidateSet('Base','Operaciones','Completo')][string]$Perfil='Base',
 [switch]$OmitirCompilacion
)
$ErrorActionPreference='Stop'
$root=(Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$state=Join-Path $root '.sitrac-local'
New-Item -ItemType Directory -Path $state -Force | Out-Null
# PowerShell 5.1 trata la salida de "java -version" (stderr) como un error
# cuando ErrorActionPreference es Stop. Validar la version sin ejecutar java.
# Dar prioridad al JDK 21 instalado incluso si JAVA_HOME apunta a JDK 25.
$jdkCandidates = @('C:\Program Files\Java\jdk-21', $env:JAVA_HOME) |
    Where-Object { -not [string]::IsNullOrWhiteSpace($_) } |
    Select-Object -Unique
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
if (-not $env:MYSQL_USER) {throw 'Establezca MYSQL_USER en esta sesion.'}
if ($null -eq $env:MYSQL_PASSWORD) {throw 'Establezca MYSQL_PASSWORD en esta sesion sin guardarla en Git.'}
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
 @{Name='pedido-service';Port=8083},
 @{Name='api-gateway';Port=8080}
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
if($Perfil -in @('Operaciones','Completo') -and -not (PuertoActivo 5672)){
 throw 'RabbitMQ no responde en localhost:5672.'
}
if(-not $OmitirCompilacion){
 Push-Location $root
 try {
   $names=($modules|ForEach-Object{$_.Name}) -join ','
   & (Join-Path $root 'mvnw.cmd') -pl $names -am -DskipTests package
   if($LASTEXITCODE -ne 0){throw 'La compilacion Maven fallo.'}
 }finally{Pop-Location}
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
  Start-Sleep -Seconds 2
}
$tracked | Export-Csv $pidFile -NoTypeInformation -Encoding UTF8
Write-Host ("Procesos SITRAC registrados: {0}" -f $tracked.Count)
Write-Host "Revisar logs en $state y ejecutar scripts\windows\Test-SITRAC360.ps1 -Perfil $Perfil."
Write-Host 'Para Angular: cd sitrac-frontend; npm ci; npm start'
 -and
        [string]$owner.CommandLine -like ("*" + $jarDirectory + "*")
   if ($trackedOwner -or $javaOwner) {
     Write-Warning ("Puerto {0} atendido por {1} (PID {2}); se omite el arranque duplicado." -f $module.Port,$module.Name,$ownerPid)
     continue
   }
   $ownerName = if ($owner) { $owner.Name } else { 'proceso desconocido' }
   throw ("Conflicto de puerto: {0} corresponde a {1} pero lo utiliza {2} (PID {3}). Revise si puede detener ese servicio antes de iniciar SITRAC." -f $module.Port,$module.Name,$ownerName,$ownerPid)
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
 Start-Sleep -Seconds 2
}
$tracked | Export-Csv $pidFile -NoTypeInformation -Encoding UTF8
Write-Host ("Procesos SITRAC registrados: {0}" -f $tracked.Count)
Write-Host "Revisar logs en $state y ejecutar scripts\windows\Test-SITRAC360.ps1 -Perfil $Perfil."
Write-Host 'Para Angular: cd sitrac-frontend; npm ci; npm start'
