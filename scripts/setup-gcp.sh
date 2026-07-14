#!/usr/bin/env bash
# Bootstrap Artifact Registry + Workload Identity Federation for GitHub Actions.
# Requires a credential with enough scopes (User Account / ADC), not a GCE VM
# with default limited scopes.
set -euo pipefail

GCP_PROJECT_ID="${GCP_PROJECT_ID:-project-45b9fd84-41fb-4262-bda}"
GCP_REGION="${GCP_REGION:-us-central1}"
AR_REPO="${AR_REPO:-ecom}"
GSA_NAME="${GSA_NAME:-github-ecom-deployer}"
POOL_ID="${POOL_ID:-github-pool}"
PROVIDER_ID="${PROVIDER_ID:-github-provider}"
GITHUB_ORG="${GITHUB_ORG:?Set GITHUB_ORG to your GitHub user or org}"
GITHUB_REPO="${GITHUB_REPO:?Set GITHUB_REPO to the repository name}"

gcloud config set project "${GCP_PROJECT_ID}"

echo "==> Enabling APIs"
gcloud services enable \
  artifactregistry.googleapis.com \
  container.googleapis.com \
  iam.googleapis.com \
  iamcredentials.googleapis.com \
  cloudresourcemanager.googleapis.com \
  sts.googleapis.com

echo "==> Creating Artifact Registry repo ${AR_REPO} (idempotent)"
gcloud artifacts repositories describe "${AR_REPO}" \
  --location="${GCP_REGION}" >/dev/null 2>&1 \
  || gcloud artifacts repositories create "${AR_REPO}" \
       --repository-format=docker \
       --location="${GCP_REGION}" \
       --description="E-com Quarkus microservices"

GSA_EMAIL="${GSA_NAME}@${GCP_PROJECT_ID}.iam.gserviceaccount.com"
echo "==> Creating deploy service account ${GSA_EMAIL}"
gcloud iam service-accounts describe "${GSA_EMAIL}" >/dev/null 2>&1 \
  || gcloud iam service-accounts create "${GSA_NAME}" \
       --display-name="GitHub Actions E-com deployer"

PROJECT_NUMBER="$(gcloud projects describe "${GCP_PROJECT_ID}" --format='value(projectNumber)')"

echo "==> Creating Workload Identity Pool / Provider"
gcloud iam workload-identity-pools describe "${POOL_ID}" \
  --location="global" >/dev/null 2>&1 \
  || gcloud iam workload-identity-pools create "${POOL_ID}" \
       --location="global" \
       --display-name="GitHub Actions pool"

PROVIDER_FULL="projects/${PROJECT_NUMBER}/locations/global/workloadIdentityPools/${POOL_ID}/providers/${PROVIDER_ID}"
gcloud iam workload-identity-pools providers describe "${PROVIDER_ID}" \
  --workload-identity-pool="${POOL_ID}" \
  --location="global" >/dev/null 2>&1 \
  || gcloud iam workload-identity-pools providers create-oidc "${PROVIDER_ID}" \
       --workload-identity-pool="${POOL_ID}" \
       --location="global" \
       --issuer-uri="https://token.actions.githubusercontent.com" \
       --attribute-mapping="google.subject=assertion.sub,attribute.actor=assertion.actor,attribute.repository=assertion.repository,attribute.repository_owner=assertion.repository_owner" \
       --attribute-condition="assertion.repository=='${GITHUB_ORG}/${GITHUB_REPO}'"

echo "==> IAM bindings"
gcloud artifacts repositories add-iam-policy-binding "${AR_REPO}" \
  --location="${GCP_REGION}" \
  --member="serviceAccount:${GSA_EMAIL}" \
  --role="roles/artifactregistry.writer" \
  --quiet

gcloud projects add-iam-policy-binding "${GCP_PROJECT_ID}" \
  --member="serviceAccount:${GSA_EMAIL}" \
  --role="roles/container.developer" \
  --condition=None \
  --quiet >/dev/null

MEMBER="principalSet://iam.googleapis.com/projects/${PROJECT_NUMBER}/locations/global/workloadIdentityPools/${POOL_ID}/attribute.repository/${GITHUB_ORG}/${GITHUB_REPO}"
gcloud iam service-accounts add-iam-policy-binding "${GSA_EMAIL}" \
  --role="roles/iam.workloadIdentityUser" \
  --member="${MEMBER}" \
  --quiet

IMAGE_BASE="${GCP_REGION}-docker.pkg.dev/${GCP_PROJECT_ID}/${AR_REPO}"

cat <<EOF

=== Configure GitHub Actions repository variables ===

GCP_PROJECT_ID=${GCP_PROJECT_ID}
GCP_REGION=${GCP_REGION}
AR_REPO=${AR_REPO}
GKE_CLUSTER=ecom-cluster
GKE_LOCATION=${GCP_REGION}
GCP_SA_EMAIL=${GSA_EMAIL}
WIP_PROVIDER=${PROVIDER_FULL}
IMAGE_BASE=${IMAGE_BASE}

Images will be:
  ${IMAGE_BASE}/product-service:<sha>
  ${IMAGE_BASE}/cart-service:<sha>
  ${IMAGE_BASE}/order-service:<sha>
  ${IMAGE_BASE}/user-service:<sha>
  ${IMAGE_BASE}/payment-service:<sha>
EOF
