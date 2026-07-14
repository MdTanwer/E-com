# Quarkus E-com Demo

Five Quarkus microservices deployed to **GKE** behind the **Kubernetes Gateway API**, with **GitHub Actions** CI/CD into **Artifact Registry**.

| Service | Path prefix | Identity API |
|---------|-------------|--------------|
| `product-service` | `/product` | `GET /api/hi` → `hi i am product-service` |
| `cart-service` | `/cart` | `GET /api/hi` → `hi i am cart-service` |
| `order-service` | `/order` | `GET /api/hi` → `hi i am order-service` |
| `user-service` | `/user` | `GET /api/hi` → `hi i am user-service` |
| `payment-service` | `/payment` | `GET /api/hi` → `hi i am payment-service` |

## Prerequisites

- JDK 21+, Maven 3.9+ (or use `./mvnw`)
- Docker (for local images)
- `gcloud` + `kubectl` with a GCP project that can create Artifact Registry and GKE
- GitHub repo with Actions enabled

Default GCP settings (override via env / GitHub variables):

| Variable | Default |
|----------|---------|
| `GCP_PROJECT_ID` | `project-45b9fd84-41fb-4262-bda` |
| `GCP_REGION` | `us-central1` |
| `AR_REPO` | `ecom` |
| `GKE_CLUSTER` | `ecom-cluster` |
| `GKE_LOCATION` | `us-central1` |

## Local development

```bash
export JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64   # if needed
./mvnw -B verify

# run one service
java -jar services/product-service/target/quarkus-app/quarkus-run.jar
curl http://localhost:8080/api/hi
curl http://localhost:8080/q/health
```

## Phase 2 — Artifact Registry + GitHub OIDC

See also [docs/gcp-bootstrap.md](docs/gcp-bootstrap.md).

Run once (needs a principal with Owner/Editor on the project; compute default SA scopes on GCE VMs are usually insufficient — use `gcloud auth login` on a machine with full access):

```bash
export GCP_PROJECT_ID=project-45b9fd84-41fb-4262-bda
export GCP_REGION=us-central1
export GITHUB_ORG=YOUR_GITHUB_ORG_OR_USER
export GITHUB_REPO=YOUR_REPO_NAME   # e.g. E-com

./scripts/setup-gcp.sh
```

What the script does:

1. Enables Artifact Registry, GKE, IAM Credentials, STS APIs
2. Creates Docker repo `ecom` in `$GCP_REGION`
3. Creates GSA `github-ecom-deployer@…`
4. Configures Workload Identity Federation for GitHub Actions
5. Grants Artifact Registry Writer + GKE deploy roles
6. Prints GitHub Actions secrets/variables to configure

Then in the GitHub repo **Settings → Secrets and variables → Actions**:

**Variables**

- `GCP_PROJECT_ID`
- `GCP_REGION`
- `AR_REPO` (`ecom`)
- `GKE_CLUSTER` (`ecom-cluster`)
- `GKE_LOCATION` (`us-central1`)
- `WIP_PROVIDER` (full resource name printed by the script)

**Secrets** (if not using variables for WIF)

- none required for keyless auth besides configuring `WIP_PROVIDER` + the GSA email as variables:

Also set:

- `GCP_SA_EMAIL` = `github-ecom-deployer@PROJECT.iam.gserviceaccount.com`

## Phase 3 — GKE + Gateway API

```bash
export GCP_PROJECT_ID=project-45b9fd84-41fb-4262-bda
export GCP_REGION=us-central1
./scripts/create-gke-cluster.sh

# after images exist in Artifact Registry (or for a first dry-run with placeholders):
./scripts/deploy.sh
```

Manifests live under [`deploy/`](deploy/). Traffic uses **Gateway API only** (no Ingress):

- `Gateway` → GKE `gke-l7-global-external-managed`
- One `HTTPRoute` per service (`/product`, `/cart`, `/order`, `/user`, `/payment`)
- Path prefix is stripped before forwarding to the pod (`/product/api/hi` → pod `/api/hi`)

Get the external address:

```bash
kubectl -n ecom get gateway ecom-gateway -o jsonpath='{.status.addresses[0].value}{"\n"}'
curl http://$IP/product/api/hi
curl http://$IP/cart/api/hi
```

## CI/CD

[`.github/workflows/ci-cd.yml`](.github/workflows/ci-cd.yml):

1. **test** — `mvn verify` on every PR/push
2. **build-push** — on `main`, build JVM images and push to Artifact Registry
3. **deploy** — on `main`, apply Kustomize / set image tags on GKE

## Layout

```
E-com/
  pom.xml
  services/{product,cart,order,user,payment}-service/
  deploy/                 # Kubernetes + Gateway API
  scripts/                # GCP bootstrap helpers
  .github/workflows/
```

## Later (out of scope here)

Real e-commerce domain, databases, auth, Quarkus #47501 (generate HTTPRoutes from the Kubernetes extension).
