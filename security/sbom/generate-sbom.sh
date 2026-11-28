#!/bin/bash
# Generate SBOM for atlas-platform-app image
set -euo pipefail

IMAGE="$1"
OUTPUT="${2:-sbom-atlas-platform-app.json}"

echo "Generating SBOM for: $IMAGE"

trivy image \
  --format spdx-json \
  --output "$OUTPUT" \
  "$IMAGE"

echo "✅ SBOM saved to $OUTPUT"
echo "  Format: SPDX JSON"
echo "  Upload to dependency tracking system for supply chain visibility"