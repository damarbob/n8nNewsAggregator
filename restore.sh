#!/bin/bash
set -e

# Prevents Git Bash on Windows from converting /tmp paths to C:/Users/...
export MSYS_NO_PATHCONV=1

# --- CONFIGURATION ---
# Load configuration from .env
if [ -f .env ]; then
    export $(grep -v '^#' .env | xargs)
else
    echo "❌ Error: .env file not found."
    exit 1
fi

if [ -z "$CONTAINER_NAME" ] || [ -z "$WORKFLOW_ID" ]; then
    echo "❌ Error: CONTAINER_NAME or WORKFLOW_ID not defined in .env"
    exit 1
fi

# The ID matches the one in backup.sh
TARGET_ID="$WORKFLOW_ID"

# Determine the host directory (Cross-platform compatibility)
if command -v cygpath &> /dev/null; then
    # Git Bash on Windows
    HOST_WORKFLOW_DIR="$(cygpath -m "$(pwd)/workflows")"
else
    # Native Linux / WSL
    HOST_WORKFLOW_DIR="$(pwd)/workflows"
fi

BACKUP_FILE="$HOST_WORKFLOW_DIR/workflow-$TARGET_ID.json"

# --- PRE-FLIGHT CHECK ---
if [ ! -f "$BACKUP_FILE" ]; then
    echo "❌ Error: Backup file not found at $BACKUP_FILE"
    exit 1
fi

if [ ! "$(docker ps -q -f name=$CONTAINER_NAME)" ]; then
    echo "❌ Error: Container '$CONTAINER_NAME' is not running."
    exit 1
fi

# --- EXECUTION ---
echo "1. Copying backup file to Docker container..."
docker cp "$BACKUP_FILE" "$CONTAINER_NAME:/tmp/restore.json"

echo "2. Importing workflow into n8n..."
# This command imports the workflow. if the ID exists, n8n usually updates it or creates a copy depending on version/settings.
# Note: Redacted information (like emails) will remain redacted and must be fixed manually.
docker exec -u node $CONTAINER_NAME n8n import:workflow --input=/tmp/restore.json

echo "3. Cleanup..."
docker exec -u 0 $CONTAINER_NAME rm -f /tmp/restore.json

echo "✅ Restore Complete!"
echo "⚠️  IMPORTANT: Since we redacted sensitive info (emails) in the backup,"
echo "you must manually open the workflow in n8n and fix any nodes with 'REDACTED_EMAIL'."
