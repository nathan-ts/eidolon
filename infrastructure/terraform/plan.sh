#!/usr/bin/env bash
# infrastructure/terraform/plan.sh
# Runs terraform plan, saves binary plan + timestamped text output.
# Usage: ./plan.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

TIMESTAMP=$(date +"%Y%m%d-%H%M%S")
PLAN_FILE="plan-${TIMESTAMP}.tfplan"
TEXT_FILE="plan-${TIMESTAMP}.txt"

echo "=== Terraform Plan ==="
echo "Timestamp: $TIMESTAMP"
echo ""

# Run plan and save binary
terraform plan -out="$PLAN_FILE"

# Generate human-readable text
terraform show "$PLAN_FILE" > "$TEXT_FILE"

echo ""
echo "Saved:"
echo "  Binary: $PLAN_FILE"
echo "  Text:   $TEXT_FILE"
echo ""
echo "To apply: terraform apply $PLAN_FILE"
echo "To commit: git add $PLAN_FILE $TEXT_FILE && git commit -m 'Terraform plan $TIMESTAMP'"
