$ErrorActionPreference='Stop'
$root=(Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$pidFile=Join-Path $root '.sitrac-local\procesos.csv'
if(-not(Test-Path $pidFile)){Write-Host 'No hay procesos registrados.';exit}
foreach($item in (Import-Csv $pidFile)){
 $p=Get-CimInstance Win32_Process -Filter "ProcessId=$($item.Pid)" -ErrorAction SilentlyContinue
 if(-not $p){continue}
 if($p.CommandLine -and $p.CommandLine.Contains([string]$item.Jar)){
    Stop-Process -Id ([int]$item.Pid) -Force
    Write-Host ("Detenido {0}" -f $item.Name)
 }else{Write-Warning ("No se detiene PID reutilizado: {0}" -f $item.Pid)}
}
Remove-Item $pidFile -Force
