# ==============================================================================
# Final Lab Examination: Containerize Django Todo App Using Docker
# Script: run_docker_demo.ps1
# Location: Lab/Experiment-15/
# Reproduces the complete Docker build, run, exec, and persistence test flow.
# ==============================================================================

$ErrorActionPreference = "Stop"

function Wait-ForServer {
    param([string]$Url = "http://localhost:8080/", [int]$MaxAttempts = 15)
    for ($i = 1; $i -le $MaxAttempts; $i++) {
        try {
            $resp = Invoke-WebRequest -Uri $Url -UseBasicParsing -TimeoutSec 2
            if ($resp.StatusCode -eq 200) { return }
        } catch {
            Start-Sleep -Seconds 1
        }
    }
    throw "Server did not become ready at $Url after $MaxAttempts attempts."
}

Write-Host "`n=== Step 1: Ensure docker-data directory exists ===" -ForegroundColor Cyan
New-Item -ItemType Directory -Force -Path "docker-data" | Out-Null

Write-Host "`n=== Step 2: Build Docker image (todo-app:v1) ===" -ForegroundColor Cyan
docker build -t todo-app:v1 .

Write-Host "`n=== Step 3: Verify Docker image ===" -ForegroundColor Cyan
docker images todo-app:v1

Write-Host "`n=== Step 4: Clean up any existing todo-app container ===" -ForegroundColor Cyan
docker rm -f todo-app 2>$null | Out-Null

Write-Host "`n=== Step 5: Run container with port 8080:8000 and volume mapping ===" -ForegroundColor Cyan
docker run -d `
  --name todo-app `
  -p 8080:8000 `
  -v "${PWD}/docker-data:/app/data" `
  todo-app:v1

Wait-ForServer -Url "http://localhost:8080/"

Write-Host "`n=== Step 6: Verify running container, logs, and /app/data ===" -ForegroundColor Cyan
docker ps --filter "name=todo-app"
docker logs todo-app
docker exec todo-app ls -la /app/data

Write-Host "`n=== Step 7: Create 2 tasks via HTTP POST and verify ===" -ForegroundColor Cyan
$session = New-Object Microsoft.PowerShell.Commands.WebRequestSession

foreach ($taskTitle in @("Docker Persistence Task 1", "Docker Persistence Task 2")) {
    $formPage = Invoke-WebRequest -Uri "http://localhost:8080/add/" -WebSession $session -UseBasicParsing
    if ($formPage.Content -match 'name="csrfmiddlewaretoken"\s+value="([^"]+)"') {
        $csrfToken = $Matches[1]
        Invoke-WebRequest -Uri "http://localhost:8080/add/" -Method POST -WebSession $session -Body @{
            csrfmiddlewaretoken = $csrfToken
            title               = $taskTitle
        } -UseBasicParsing | Out-Null
    }
}

$beforeStop = (Invoke-WebRequest -Uri "http://localhost:8080/" -UseBasicParsing).Content
Write-Host "Before stop - Task 1 present:" ($beforeStop -match "Docker Persistence Task 1")
Write-Host "Before stop - Task 2 present:" ($beforeStop -match "Docker Persistence Task 2")

Write-Host "`n=== Step 8: Verify SQLite database inside docker-data/ ===" -ForegroundColor Cyan
Get-ChildItem -Path "docker-data" | Select-Object Name, Length

Write-Host "`n=== Step 9: Stop and remove container ===" -ForegroundColor Cyan
docker stop todo-app
docker rm todo-app

Write-Host "`n=== Step 10: Recreate container with same image and volume ===" -ForegroundColor Cyan
docker run -d `
  --name todo-app `
  -p 8080:8000 `
  -v "${PWD}/docker-data:/app/data" `
  todo-app:v1

Wait-ForServer -Url "http://localhost:8080/"
docker ps --filter "name=todo-app"

Write-Host "`n=== Step 11: Verify data persisted after container recreation ===" -ForegroundColor Cyan
$afterRecreate = (Invoke-WebRequest -Uri "http://localhost:8080/" -UseBasicParsing).Content
Write-Host "After recreate - Task 1 present:" ($afterRecreate -match "Docker Persistence Task 1")
Write-Host "After recreate - Task 2 present:" ($afterRecreate -match "Docker Persistence Task 2")

Write-Host "`n=== Done! Application is running at http://localhost:8080/ ===" -ForegroundColor Green
