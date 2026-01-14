#!/bin/bash
set -e

# Prevents Git Bash on Windows from converting /tmp paths to C:/Users/...
# This environment variable is ignored on native Linux.
export MSYS_NO_PATHCONV=1

# --- CONFIGURATION ---
# Load configuration from .env
if [ -f .env ]; then
    # Load env vars, handling comments and empty lines roughly
    export $(grep -v '^#' .env | xargs)
else
    echo "❌ Error: .env file not found."
    exit 1
fi

if [ -z "$CONTAINER_NAME" ] || [ -z "$WORKFLOW_ID" ]; then
    echo "❌ Error: CONTAINER_NAME or WORKFLOW_ID not defined in .env"
    exit 1
fi

TARGET_ID="$WORKFLOW_ID" 

# Determine the host directory
# We need to manually handle path conversion for Docker on Windows
# because MSYS_NO_PATHCONV=1 disables the automatic one.
if command -v cygpath &> /dev/null; then
    # Git Bash detected: Convert /c/path to C:/path
    HOST_WORKFLOW_DIR="$(cygpath -m "$(pwd)/workflows")"
else
    # Native Linux or other environment
    HOST_WORKFLOW_DIR="$(pwd)/workflows"
fi

# --- PRE-FLIGHT CHECK ---
if [ ! "$(docker ps -q -f name=$CONTAINER_NAME)" ]; then
    echo "❌ Error: Container '$CONTAINER_NAME' is not running."
    exit 1
fi

# --- EXECUTION ---
echo "1. Exporting ONLY workflow $TARGET_ID from Docker..."

# Clean up any potential leftover from previous runs inside the container
docker exec -u node $CONTAINER_NAME rm -f /tmp/exported_workflow.json || true

# Export the workflow to a specific file
# --backup conflicts with --id, so we use --pretty and specify the output file directly
docker exec -u node $CONTAINER_NAME n8n export:workflow --id $TARGET_ID --pretty --output=/tmp/exported_workflow.json

echo "2. Redacting sensitive info..."
# We run sed INSIDE the container to strip the email before it ever reaches the host
# This avoids dependency issues on Windows (sed/perl checks)
docker exec -u node $CONTAINER_NAME sed -i 's/ibn\.damr@gmail\.com/REDACTED_EMAIL/g' /tmp/exported_workflow.json

echo "3. Copying to Host..."
mkdir -p "$HOST_WORKFLOW_DIR"

# Copy the file out and rename it nicely
docker cp "$CONTAINER_NAME:/tmp/exported_workflow.json" "$HOST_WORKFLOW_DIR/workflow-$TARGET_ID.json"

echo "4. Cleanup..."
docker exec -u node $CONTAINER_NAME rm -f /tmp/exported_workflow.json

echo "✅ Success! News Aggregator workflow backed up to $HOST_WORKFLOW_DIR/workflow-$TARGET_ID.json"