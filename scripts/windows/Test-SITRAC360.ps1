param([ValidateSet('Base','Operaciones','Completo')][string]$Perfil='Base')
$root=(Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$state=Join-Path $root '.sitrac-local'
New-Item -Path $state -ItemType Directory -Force|Out-Null
$services=@(@{Name='MySQL';Port=3306},@{Name='Eureka';Port=8761},@{Name='Auth';Port=8081},@{Name='Clientes';Port=8082},@{Name='Pedidos';Port=8083},@{Name='Gateway';Port=8080})
if($Perfil -in @('Operaciones','Completo')){$services+=@(@{Name='RabbitMQ';Port=5672},@{Name='Conductores';Port=8084},@{Name='Flota';Port=8085},@{Name='Programacion';Port=8086},@{Name='Viajes';Port=8087})}
if($Perfil -eq 'Completo'){$services+=@(@{Name='Combustible';Port=8090},@{Name='Notificaciones';Port=8091})}
$results=foreach($s in $services){
 $tcp=New-Object Net.Sockets.TcpClient;$ok=$false
 try{$t=$tcp.ConnectAsync('127.0.0.1',[int]$s.Port);$ok=$t.Wait(900) -and $tcp.Connected}
 catch{$ok=$false}finally{$tcp.Close()}
 $estado = if ($ok) { 'OK' } else { 'FALLA' }
 $proceso = '-'
 if ($ok -and $s.Name -notin @('MySQL','RabbitMQ')) {
   $listener = Get-NetTCPConnection -LocalPort ([int]$s.Port) -State Listen -ErrorAction SilentlyContinue |
      Select-Object -First 1
   if ($listener) {
     $owner = Get-Process -Id $listener.OwningProcess -ErrorAction SilentlyContinue
     if ($owner) {
       $proceso = $owner.ProcessName
       if ($owner.ProcessName -notmatch '^javaw?
}
$results|Format-Table -AutoSize
$results|Export-Csv (Join-Path $state 'evidencia-puertos.csv') -NoTypeInformation -Encoding UTF8
Write-Host 'ATENCION: prueba de puertos NO equivale a prueba funcional HTTP/MySQL/RabbitMQ.'
if(($results|Where-Object{$_.EstadoTCP -ne 'OK'}).Count -gt 0){exit 1}
) {
         $estado = 'PUERTO AJENO'
       }
     }
   }
 }
 [pscustomobject]@{Fecha=(Get-Date).ToString('s');Servicio=$s.Name;Puerto=$s.Port;EstadoTCP=$estado;Proceso=$proceso}
}
$results|Format-Table -AutoSize
$results|Export-Csv (Join-Path $state 'evidencia-puertos.csv') -NoTypeInformation -Encoding UTF8
Write-Host 'ATENCION: prueba de puertos NO equivale a prueba funcional HTTP/MySQL/RabbitMQ.'
if(($results|Where-Object{$_.EstadoTCP -eq 'FALLA'}).Count -gt 0){exit 1}
