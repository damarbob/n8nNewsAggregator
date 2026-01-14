# Load configuration from .env
$EnvFilePath = Join-Path $(Get-Location) ".env"
if (Test-Path $EnvFilePath) {
    Get-Content $EnvFilePath | ForEach-Object {
        if ($_ -match '^([^#=]+)=(.*)$') {
            $name = $matches[1].Trim()
            $value = $matches[2].Trim()
            Set-Variable -Name $name -Value $value -Scope script
        }
    }
} else {
    Write-Error "❌ Error: .env file not found."
    exit 1
}

# Configuration derived from .env
$ContainerName = $metrics_CONTAINER_NAME # Handle potential variable name conflicts or just use the imported one
# Actually, the simple parsing above sets variables directly. 
# Let's rely on the names in .env: CONTAINER_NAME and WORKFLOW_ID

if (-not $script:CONTAINER_NAME -or -not $script:WORKFLOW_ID) {
    Write-Error "❌ Error: CONTAINER_NAME or WORKFLOW_ID not defined in .env"
    exit 1
}

$ContainerName = $script:CONTAINER_NAME
$TargetId = $script:WORKFLOW_ID
$HostWorkflowDir = Join-Path $(Get-Location) "workflows"

$ErrorActionPreference = "Stop"

$BackupFile = Join-Path $HostWorkflowDir "workflow-$TargetId.json"

# --- PRE-FLIGHT CHECK ---
if (-not (Test-Path $BackupFile)) {
    Write-Error "❌ Error: Backup file not found at $BackupFile"
    exit 1
}

$ContainerId = docker ps -q -f name=$ContainerName
if (-not $ContainerId) {
    Write-Error "❌ Error: Container '$ContainerName' is not running."
    exit 1
}

# --- EXECUTION ---
Write-Host "1. Copying backup file to Docker container..."
docker cp "$BackupFile" "$($ContainerName):/tmp/restore.json"

Write-Host "2. Importing workflow into n8n..."
# This command imports the workflow.
docker exec -u node $ContainerName n8n import:workflow --input=/tmp/restore.json

Write-Host "3. Cleanup..."
docker exec -u 0 $ContainerName rm -f /tmp/restore.json

Write-Host "✅ Restore Complete!"
Write-Host "⚠️  IMPORTANT: Since sensitive info (emails) might be redacted in the backup,"
Write-Host "you must manually open the workflow in n8n and fix any nodes with 'REDACTED_EMAIL'."
