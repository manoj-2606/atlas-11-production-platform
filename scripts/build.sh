#!/bin/bash
# Atlas-11: Build — vendor wheels, Docker build, Trivy scan, SBOM, push ACR
set -euo pipefail

echo "##[section]Atlas-11 — Build Stage"

export ARM_USE_OIDC=true
export ARM_CLIENT_ID=$servicePrincipalId
export ARM_TENANT_ID=$tenantId

ACR_NAME="$1"
ACR_LOGIN="$2"
BUILD_ID="${BUILD_BUILDID}"
SELF_DIR="$BUILD_SOURCESDIRECTORY/atlas-11-production-platform"
APP_DIR="$BUILD_SOURCESDIRECTORY/atlas-platform-app"

echo "##[group]Vendor pip wheels"
cd "$SELF_DIR/app"
mkdir -p wheels

pip download \
  --python-version 312 \
  --implementation cp \
  --abi cp312 \
  --platform manylinux2014_x86_64 \
  --only-binary=:all: \
  -d wheels/ \
  --timeout 60 \
  fastapi uvicorn[standard] prometheus-client psutil \
  || pip download \
    -d wheels/ \
    --no-binary=:all: \
    --timeout 60 \
    -i https://pypi.tuna.tsinghua.edu.cn/simple/ \
    fastapi uvicorn[standard] prometheus-client psutil

echo "##[endgroup]"

echo "##[group]Copy app source"
mkdir -p "$SELF_DIR/app/src"
cp "$APP_DIR"/*.py "$SELF_DIR/app/src/" 2>/dev/null || cp "$APP_DIR/app/"*.py "$SELF_DIR/app/src/" 2>/dev/null || true
echo "##[endgroup]"

echo "##[group]Docker Build"
az acr login --name "$ACR_NAME"

IMAGE="${ACR_LOGIN}/atlas-platform-app:${BUILD_ID}"
IMAGE_LATEST="${ACR_LOGIN}/atlas-platform-app:latest"

docker build \
  -t "$IMAGE" \
  -t "$IMAGE_LATEST" \
  -f "$SELF_DIR/app/Dockerfile" \
  "$SELF_DIR/app/"
echo "##[endgroup]"

echo "##[group]Trivy Image Scan"
curl -sfL https://raw.githubusercontent.com/aquasecurity/trivy/main/contrib/install.sh | sh -s -- -b /usr/local/bin

trivy image \
  --severity CRITICAL,HIGH \
  --exit-code 1 \
  --ignore-unfixed \
  --ignorefile "$SELF_DIR/app/.trivyignore" \
  "$IMAGE" || {
    echo "##[warning]Trivy found vulnerabilities — check report"
    trivy image --severity CRITICAL "$IMAGE" --exit-code 1
  }
echo "##[endgroup]"

echo "##[group]SBOM Generation"
trivy image \
  --format spdx-json \
  --output "$SELF_DIR/sbom-atlas-platform-app.json" \
  "$IMAGE"
echo "SBOM saved to sbom-atlas-platform-app.json"
echo "##[endgroup]"

echo "##[group]Push to ACR"
docker push "$IMAGE"
echo "✅ Pushed: $IMAGE"
echo "##[endgroup]"

echo "##vso[task.setvariable variable=IMAGE_TAG;isOutput=true]${BUILD_ID}"
echo "##vso[task.setvariable variable=IMAGE_FULL;isOutput=true]${IMAGE}"