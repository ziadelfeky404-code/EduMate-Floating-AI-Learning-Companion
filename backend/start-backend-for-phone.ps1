# Starts the EduMate backend so a phone on the same Wi-Fi can reach it.
# Usage:  .\start-backend-for-phone.ps1
$ErrorActionPreference = 'Stop'
Set-Location -Path $PSScriptRoot

$ip = (Get-NetIPAddress -AddressFamily IPv4 |
  Where-Object { $_.InterfaceAlias -eq 'Ethernet' -and $_.IPAddress -notlike '169.254*' } |
  Select-Object -First 1 -ExpandProperty IPAddress)

Write-Host 'EduMate backend starting...' -ForegroundColor Cyan
Write-Host ("Local:    http://localhost:3001/api/v1/health")
if ($ip) {
  Write-Host ("Phone:    http://$ip`:3001/api/v1/health") -ForegroundColor Green
  Write-Host ("Rebuild the app with: --dart-define=EDUMATE_BACKEND_URL=http://$ip`:3001/api/v1") -ForegroundColor DarkGray
}

npm run build
if ($LASTEXITCODE -ne 0) { throw 'Backend build failed.' }

npm start
