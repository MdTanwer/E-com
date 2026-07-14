# GCP bootstrap checklist

Use this when VM default scopes are insufficient (typical on GCE: `ACCESS_TOKEN_SCOPE_INSUFFICIENT`).

## One-time from a privileged machine

```bash
# Authenticate as a user with Owner/Editor on the project
gcloud auth login
gcloud config set project project-45b9fd84-41fb-4262-bda

export GCP_PROJECT_ID=project-45b9fd84-41fb-4262-bda
export GCP_REGION=us-central1
export GITHUB_ORG=<your-github-user-or-org>
export GITHUB_REPO=<your-repo-name>

./scripts/setup-gcp.sh
./scripts/create-gke-cluster.sh
```

Copy the printed values into GitHub **Settings → Secrets and variables → Actions → Variables**:

| Variable | Example |
|----------|---------|
| `GCP_PROJECT_ID` | `project-45b9fd84-41fb-4262-bda` |
| `GCP_REGION` | `us-central1` |
| `AR_REPO` | `ecom` |
| `GKE_CLUSTER` | `ecom-cluster` |
| `GKE_LOCATION` | `us-central1` |
| `GCP_SA_EMAIL` | `github-ecom-deployer@….iam.gserviceaccount.com` |
| `WIP_PROVIDER` | `projects/NUM/locations/global/workloadIdentityPools/github-pool/providers/github-provider` |

Then push to `main` to run CI build/push/deploy.

## Manual first deploy (after images exist)

```bash
gcloud container clusters get-credentials ecom-cluster --region us-central1
export IMAGE_TAG=<git-sha-or-latest>
./scripts/deploy.sh
```
