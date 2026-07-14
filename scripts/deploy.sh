#!/usr/bin/env bash
# Apply Kubernetes + Gateway API manifests.
# Optional: IMAGE_TAG (default latest), IMAGE_BASE, GCP_PROJECT_ID, GCP_REGION, AR_REPO
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GCP_PROJECT_ID="${GCP_PROJECT_ID:-project-45b9fd84-41fb-4262-bda}"
GCP_REGION="${GCP_REGION:-us-central1}"
AR_REPO="${AR_REPO:-ecom}"
IMAGE_TAG="${IMAGE_TAG:-latest}"
IMAGE_BASE="${IMAGE_BASE:-${GCP_REGION}-docker.pkg.dev/${GCP_PROJECT_ID}/${AR_REPO}}"

TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT
cp -a "${ROOT}/deploy/." "${TMP}/"
cd "${TMP}"

SERVICES=(product-service cart-service order-service user-service payment-service)
for svc in "${SERVICES[@]}"; do
  short="${svc%-service}"
  image="${IMAGE_BASE}/${svc}:${IMAGE_TAG}"
  sed -i "s|IMAGE_PLACEHOLDER/${svc}:latest|${image}|g" "apps/${short}/deployment.yaml"
done

kubectl apply -k .
echo "Applied manifests with IMAGE_BASE=${IMAGE_BASE} IMAGE_TAG=${IMAGE_TAG}"
kubectl -n ecom get gateway,httproute,deploy,svc
