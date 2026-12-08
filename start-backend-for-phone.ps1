# EduMate - start the backend so a physical phone on the same Wi-Fi can reach it.
# The checked-in backend/.env binds to 127.0.0.1 by default, which a phone cannot reach.
# This script overrides HOST only for this process; it does not edit .env.

$ErrorActionPreference = 'Stop'
$backendDir = Join-Path $PSScriptRoot 'backend'

Write-Host 'EduMate backend (LAN mode)' -ForegroundColor Cyan
Write-Host "LAN address baked into the APK: http://192.168.1.4:3001/api/v1"
Write-Host 'If your computer IP changed, rebuild the APK with the new --dart-define value.'
Write-Host ''

$env:HOST = '0.0.0.0'
$env:PORT = '3001'
Set-Location $backendDir

Write-Host 'Starting on http://0.0.0.0:3001 ...' -ForegroundColor Green
Write-Host 'Leave this window open while testing on the phone. Press Ctrl+C to stop.'
Write-Host ''
npm start
