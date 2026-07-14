#!/usr/bin/env bash
# Create a GKE cluster with Gateway API (GKE Gateway controller) enabled.
set -euo pipefail

GCP_PROJECT_ID="${GCP_PROJECT_ID:-project-45b9fd84-41fb-4262-bda}"
GCP_REGION="${GCP_REGION:-us-central1}"
GKE_CLUSTER="${GKE_CLUSTER:-ecom-cluster}"
GKE_LOCATION="${GKE_LOCATION:-${GCP_REGION}}"

gcloud config set project "${GCP_PROJECT_ID}"

echo "==> Enabling container API"
gcloud services enable container.googleapis.com compute.googleapis.com

if gcloud container clusters describe "${GKE_CLUSTER}" --region="${GKE_LOCATION}" >/dev/null 2>&1; then
  echo "Cluster ${GKE_CLUSTER} already exists"
else
  echo "==> Creating Autopilot cluster ${GKE_CLUSTER} in ${GKE_LOCATION}"
  gcloud container clusters create-auto "${GKE_CLUSTER}" \
    --region="${GKE_LOCATION}" \
    --release-channel=regular
fi

echo "==> Fetching credentials"
gcloud container clusters get-credentials "${GKE_CLUSTER}" --region="${GKE_LOCATION}"

echo "==> Gateway API CRDs / GKE Gateway controller are available on supported GKE versions"
kubectl api-resources | grep -E 'gateway|httproute' || true

echo "Done. Deploy with: ./scripts/deploy.sh"
