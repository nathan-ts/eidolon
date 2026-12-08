#!/usr/bin/env bash
# infrastructure/terraform/plan.sh
# Runs terraform plan, saves binary plan + timestamped text output to plans/.
# Usage: ./plan.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

PLANS_DIR="$SCRIPT_DIR/plans"
mkdir -p "$PLANS_DIR"

TIMESTAMP=$(date +"%Y%m%d-%H%M%S")
PLAN_FILE="$PLANS_DIR/plan-${TIMESTAMP}.tfplan"
TEXT_FILE="$PLANS_DIR/plan-${TIMESTAMP}.txt"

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
echo "To commit: git add $TEXT_FILE && git commit -m 'Terraform plan $TIMESTAMP'"
echo ""
echo "=== Apply ==="
terraform apply "$PLAN_FILE"
