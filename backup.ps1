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

if (-not $script:CONTAINER_NAME -or -not $script:WORKFLOW_ID) {
    Write-Error "❌ Error: CONTAINER_NAME or WORKFLOW_ID not defined in .env"
    exit 1
}

$ContainerName = $script:CONTAINER_NAME
$TargetId = $script:WORKFLOW_ID
$HostWorkflowDir = Join-Path $(Get-Location) "workflows"

$ErrorActionPreference = "Stop"

# --- PRE-FLIGHT CHECK ---
$ContainerId = docker ps -q -f name=$ContainerName
if (-not $ContainerId) {
    Write-Error "❌ Error: Container '$ContainerName' is not running."
    exit 1
}

# --- EXECUTION ---
Write-Host "1. Exporting ONLY workflow $TargetId from Docker..."

# Clean up inside container
docker exec -u node $ContainerName rm -f /tmp/exported_workflow.json

# Export to temp file in container
docker exec -u node $ContainerName n8n export:workflow --id $TargetId --pretty --output=/tmp/exported_workflow.json

Write-Host "2. Redacting sensitive info..."
# Run sed INSIDE the container to strip the email. 
# This works because the container is Linux, even though we are on Windows!
docker exec -u node $ContainerName sed -i "s/ibn\.damr@gmail\.com/REDACTED_EMAIL/g" /tmp/exported_workflow.json

Write-Host "3. Copying to Host..."
if (-not (Test-Path $HostWorkflowDir)) {
    New-Item -ItemType Directory -Force -Path $HostWorkflowDir | Out-Null
}

# Copy to host
docker cp "$($ContainerName):/tmp/exported_workflow.json" "$HostWorkflowDir\workflow-$TargetId.json"

Write-Host "4. Cleanup..."
docker exec -u node $ContainerName rm -f /tmp/exported_workflow.json

Write-Host "✅ Success! News Aggregator workflow backed up to $HostWorkflowDir\workflow-$TargetId.json"
