# ==============================================================================
# Final Lab Examination: Containerize Django Todo App Using Docker
# Script: run_docker_demo.ps1
# Location: Lab/Experiment-15/
# ==============================================================================

$ErrorActionPreference = "Stop"

Write-Host "`n=== Step 1: Ensure docker-data directory exists ===" -ForegroundColor Cyan
New-Item -ItemType Directory -Force -Path "docker-data" | Out-Null

Write-Host "`n=== Step 2: Build Docker image (todo-app:v1) ===" -ForegroundColor Cyan
docker build -t todo-app:v1 .

Write-Host "`n=== Step 3: Verify Docker image ===" -ForegroundColor Cyan
docker images todo-app:v1

Write-Host "`n=== Step 4: Remove any old todo-app container ===" -ForegroundColor Cyan
docker rm -f todo-app 2>$null | Out-Null

Write-Host "`n=== Step 5: Run container with port 8080:8000 and volume mapping ===" -ForegroundColor Cyan
docker run -d `
  --name todo-app `
  -p 8080:8000 `
  -v "${PWD}/docker-data:/app/data" `
  todo-app:v1

Start-Sleep -Seconds 3

Write-Host "`n=== Step 6: Verify running container and logs ===" -ForegroundColor Cyan
docker ps --filter "name=todo-app"
docker logs todo-app

Write-Host "`n=== Step 7: Verify SQLite database inside docker-data/ ===" -ForegroundColor Cyan
Get-ChildItem -Path "docker-data"

Write-Host "`n=== Step 8: Test persistence (stop, remove, recreate container) ===" -ForegroundColor Cyan
docker stop todo-app
docker rm todo-app
docker run -d `
  --name todo-app `
  -p 8080:8000 `
  -v "${PWD}/docker-data:/app/data" `
  todo-app:v1

Start-Sleep -Seconds 3
docker ps --filter "name=todo-app"

Write-Host "`n=== Done! Application is running at http://localhost:8080/ ===" -ForegroundColor Green
