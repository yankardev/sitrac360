param(
 [ValidateSet('Base','Operaciones','Completo')][string]$Perfil='Base',
 [switch]$OmitirCompilacion
)
$ErrorActionPreference='Stop'
$root=(Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$state=Join-Path $root '.sitrac-local'
New-Item -ItemType Directory -Path $state -Force | Out-Null
if (-not $env:JAVA_HOME -and (Test-Path 'C:\Program Files\Java\jdk-21\bin\java.exe')) {
  $env:JAVA_HOME='C:\Program Files\Java\jdk-21'
}
if (-not $env:JAVA_HOME) { throw 'Configure JAVA_HOME con su JDK 21.' }
$java=Join-Path $env:JAVA_HOME 'bin\java.exe'
if (-not (Test-Path $java)) { throw 'JDK 21 no encontrado.' }
if ((& $java -version 2>&1 | Out-String) -notmatch 'version "21') {throw 'Se requiere Java 21.'}
$env:Path=(Split-Path $java)+';'+$env:Path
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
$started=@()
foreach($module in $modules){
 if(PuertoActivo $module.Port){Write-Warning ("Puerto {0} ocupado; se omite {1}." -f $module.Port,$module.Name);continue}
 $target=Join-Path (Join-Path $root $module.Name) 'target'
 $jar=Get-ChildItem $target -Filter '*.jar' -File -ErrorAction SilentlyContinue |
      Where-Object{$_.Name -notlike '*-sources.jar'} |
      Sort-Object LastWriteTime -Descending | Select-Object -First 1
 if(-not $jar){throw "JAR no encontrado para $($module.Name)."}
 $p=Start-Process -FilePath $java -ArgumentList @('-jar',('"'+$jar.FullName+'"')) -WorkingDirectory $root -PassThru -RedirectStandardOutput (Join-Path $state ($module.Name+'.log')) -RedirectStandardError (Join-Path $state ($module.Name+'.err.log'))
 $started += [pscustomobject]@{Name=$module.Name;Pid=$p.Id;Jar=$jar.FullName;Port=$module.Port}
 Write-Host ("Iniciado {0} PID {1}" -f $module.Name,$p.Id)
 Start-Sleep -Seconds 2
}
$started|Export-Csv (Join-Path $state 'procesos.csv') -NoTypeInformation -Encoding UTF8
Write-Host "Revisar logs en $state y ejecutar scripts\windows\Test-SITRAC360.ps1 -Perfil $Perfil."
Write-Host 'Para Angular: cd sitrac-frontend; npm ci; npm start'
