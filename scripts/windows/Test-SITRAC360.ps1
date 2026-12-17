param(
 [ValidateSet('Base','Operaciones','Completo')][string]$Perfil='Base',
 [ValidateSet('Local','Docker')][string]$Modo='Local',
 [switch]$IncluirFrontend,
 [ValidateRange(0,180)][int]$EsperaRegistroSegundos=60
)
$root=(Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$state=Join-Path $root '.sitrac-local'
New-Item -Path $state -ItemType Directory -Force|Out-Null
$mysqlPort=if($Modo -eq 'Docker'){3307}else{3306}
$gatewayPort=if($Modo -eq 'Docker'){8088}else{8080}
$services=@(
 @{Name='MySQL';Port=$mysqlPort;Tipo='Infra'},
 @{Name='Eureka';Port=8761;Tipo='Spring'},
 @{Name='Auth';Port=8081;Tipo='Spring';App='auth-service'},
 @{Name='Clientes';Port=8082;Tipo='Spring';App='cliente-service'},
 @{Name='Pedidos';Port=8083;Tipo='Spring';App='pedido-service'},
 @{Name='Gateway';Port=$gatewayPort;Tipo='Spring';App='api-gateway'}
)
if($Perfil -in @('Operaciones','Completo')){
 $services+=@(
  @{Name='RabbitMQ';Port=5672;Tipo='Infra'},
  @{Name='Conductores';Port=8084;Tipo='Spring';App='conductor-service'},
  @{Name='Flota';Port=8085;Tipo='Spring';App='flota-service'},
  @{Name='Programacion';Port=8086;Tipo='Spring';App='programacion-service'},
  @{Name='Viajes';Port=8087;Tipo='Spring';App='viaje-service'}
 )
}
if($Perfil -eq 'Completo'){
 $services+=@(
  @{Name='Combustible';Port=8090;Tipo='Spring';App='combustible-service'},
  @{Name='Notificaciones';Port=8091;Tipo='Spring';App='notification-service'}
 )
}
if($IncluirFrontend -or $Modo -eq 'Docker'){
 $services+=@(@{Name='Frontend';Port=4200;Tipo='Web'})
}
$results=foreach($s in $services){
 $tcp=New-Object Net.Sockets.TcpClient
 $ok=$false
 try{$t=$tcp.ConnectAsync('127.0.0.1',[int]$s.Port);$ok=$t.Wait(900) -and $tcp.Connected}
 catch{$ok=$false}finally{$tcp.Close()}
 $estado=if($ok){'OK'}else{'FALLA'}
 $proceso='-'
 $salud=if($s.Tipo -eq 'Infra'){'-'}else{'SIN RESPUESTA'}
 if($ok -and $Modo -eq 'Local' -and $s.Tipo -eq 'Spring'){
   $listener=Get-NetTCPConnection -LocalPort ([int]$s.Port) -State Listen -ErrorAction SilentlyContinue|Select-Object -First 1
   if($listener){
     $owner=Get-Process -Id $listener.OwningProcess -ErrorAction SilentlyContinue
     if($owner){
       $proceso=$owner.ProcessName
       if($owner.ProcessName -notin @('java','javaw')){$estado='PUERTO AJENO'}
     }
   }
 }
 if($estado -eq 'OK' -and $s.Tipo -eq 'Spring'){
   try{
     $h=Invoke-RestMethod -Uri "http://127.0.0.1:$($s.Port)/actuator/health" -TimeoutSec 5 -ErrorAction Stop
     $salud=if($h.status){[string]$h.status}else{'RESPUESTA INVALIDA'}
   }catch{
     $salud=if($_.Exception.Response){'HTTP '+[int]$_.Exception.Response.StatusCode}else{'SIN RESPUESTA'}
   }
 }
 if($estado -eq 'OK' -and $s.Tipo -eq 'Web'){
   try{
     $web=Invoke-WebRequest -Uri "http://127.0.0.1:$($s.Port)/" -UseBasicParsing -TimeoutSec 10 -ErrorAction Stop
     $salud=if($web.StatusCode -eq 200){'UP'}else{"HTTP $($web.StatusCode)"}
   }catch{$salud='SIN RESPUESTA'}
 }
 [pscustomobject]@{
   Fecha=(Get-Date).ToString('s');Servicio=$s.Name;Puerto=$s.Port;EstadoTCP=$estado;
   SaludHTTP=$salud;RegistroEureka=if($s.App){'PENDIENTE'}else{'-'};
   Proceso=$proceso;App=$s.App
 }
}
# Eureka puede tardar un ciclo de renovacion en registrar todos los clientes.
$eureka=$results|Where-Object{$_.Servicio -eq 'Eureka'}
$expected=@($results|Where-Object{$_.App -and $_.SaludHTTP -eq 'UP'})
if($eureka.SaludHTTP -eq 'UP' -and $expected.Count -gt 0){
 $limite=(Get-Date).AddSeconds($EsperaRegistroSegundos)
 do{
   try{
     $registry=Invoke-RestMethod -Uri 'http://127.0.0.1:8761/eureka/apps' -Headers @{Accept='application/json'} -TimeoutSec 5 -ErrorAction Stop
     foreach($item in $expected){
       $app=@($registry.applications.application|Where-Object{$_.name -eq $item.App})
       $up=@($app|ForEach-Object{$_.instance}|Where-Object{$_.status -eq 'UP'})
       $item.RegistroEureka=if($up.Count -gt 0){'UP'}else{'NO REGISTRADO'}
     }
     if(@($expected|Where-Object{$_.RegistroEureka -ne 'UP'}).Count -eq 0){break}
   }catch{}
   if((Get-Date) -ge $limite){break}
   Start-Sleep -Seconds 3
 }while($true)
}
$columns=@('Fecha','Servicio','Puerto','EstadoTCP','SaludHTTP','RegistroEureka','Proceso')
$results|Select-Object -Property $columns|Format-Table -AutoSize
$results|Select-Object -Property $columns|Export-Csv (Join-Path $state 'evidencia-puertos.csv') -NoTypeInformation -Encoding UTF8
Write-Host 'MySQL y RabbitMQ: TCP. Spring: salud HTTP y registro Eureka. Frontend: HTTP.'
Write-Host 'Esto no sustituye las pruebas funcionales de login, clientes, pedidos, viajes y notificaciones.'
$failures=@($results|Where-Object{
 $_.EstadoTCP -ne 'OK' -or $_.SaludHTTP -notin @('-','UP') -or $_.RegistroEureka -notin @('-','UP')
})
if($failures.Count -gt 0){
 Write-Host ("FALLA: {0} comprobaciones pendientes." -f $failures.Count) -ForegroundColor Red
 exit 1
}
Write-Host 'OK: todas las comprobaciones seleccionadas aprobadas.' -ForegroundColor Green
exit 0
