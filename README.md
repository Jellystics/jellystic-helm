# jellystics-helm

Helm chart for [Jellystics](https://github.com/Jellystics/Jellystics) — Jellyfin statistics tracker.

Bundles PostgreSQL 18 as a pod (no operator required). Supports Gateway API (HTTPRoute) and classic Ingress.

## Prerequisites

- Kubernetes 1.25+
- Helm 3.x

## Install

```bash
helm install jellystics . \
  --namespace jellystics \
  --create-namespace \
  --set jellystics.jwtSecret="$(openssl rand -hex 32)" \
  --set jellystics.timezone="Europe/Paris" \
  --set postgresql.password="$(openssl rand -hex 16)"
```

With Gateway API (recommended — Cilium, Envoy Gateway, Traefik v3, etc.):

```bash
helm install jellystics . \
  --namespace jellystics \
  --create-namespace \
  --set jellystics.jwtSecret="$(openssl rand -hex 32)" \
  --set jellystics.timezone="Europe/Paris" \
  --set postgresql.password="$(openssl rand -hex 16)" \
  --set httpRoute.enabled=true \
  --set "httpRoute.parentRefs[0].name=my-gateway" \
  --set "httpRoute.parentRefs[0].namespace=gateway-system" \
  --set "httpRoute.hostnames[0]=jellystics.example.com"
```

With classic Ingress:

```bash
helm install jellystics . \
  --namespace jellystics \
  --create-namespace \
  --set jellystics.jwtSecret="$(openssl rand -hex 32)" \
  --set jellystics.timezone="Europe/Paris" \
  --set postgresql.password="$(openssl rand -hex 16)" \
  --set ingress.enabled=true \
  --set ingress.className=traefik \
  --set "ingress.hosts[0].host=jellystics.example.com" \
  --set "ingress.hosts[0].paths[0].path=/" \
  --set "ingress.hosts[0].paths[0].pathType=Prefix"
```

With an external PostgreSQL (CNPG, managed cloud, etc.):

```bash
helm install jellystics . \
  --namespace jellystics \
  --create-namespace \
  --set jellystics.jwtSecret="$(openssl rand -hex 32)" \
  --set jellystics.timezone="Europe/Paris" \
  --set postgresql.enabled=false \
  --set externalDatabase.host=my-postgres.example.com \
  --set externalDatabase.password=secret
```

## Values

### Jellystics

| Key | Default | Description |
|-----|---------|-------------|
| `jellystics.jwtSecret` | `""` | **Required.** JWT signing secret. |
| `jellystics.timezone` | `UTC` | Timezone (e.g. `Europe/Paris`). |
| `jellystics.metricsApiKey` | `""` | Pre-seeds an API key for `/metrics`. Required with `disableDashboard: true`. |
| `jellystics.disableDashboard` | `false` | Serve only API + `/metrics`, no frontend. |
| `jellystics.existingSecret` | `""` | Use an existing Secret instead of creating one. Must contain `JWT_SECRET`. |

### PostgreSQL (bundled)

| Key | Default | Description |
|-----|---------|-------------|
| `postgresql.enabled` | `true` | Deploy bundled PostgreSQL 18 pod. Set to `false` to use `externalDatabase`. |
| `postgresql.password` | `""` | **Required when postgresql.enabled=true.** |
| `postgresql.username` | `jellystics` | PostgreSQL username. |
| `postgresql.database` | `jellystics` | PostgreSQL database name. |
| `postgresql.image` | `postgres:18.1` | PostgreSQL image. |
| `postgresql.storage.size` | `10Gi` | PVC size for PostgreSQL data. |
| `postgresql.storage.storageClass` | `""` | StorageClass (defaults to cluster default). |

### External database

| Key | Default | Description |
|-----|---------|-------------|
| `externalDatabase.host` | `""` | **Required when postgresql.enabled=false.** |
| `externalDatabase.port` | `5432` | PostgreSQL port. |
| `externalDatabase.username` | `jellystics` | PostgreSQL username. |
| `externalDatabase.password` | `""` | PostgreSQL password. |
| `externalDatabase.database` | `jellystics` | PostgreSQL database name. |

### Networking

| Key | Default | Description |
|-----|---------|-------------|
| `httpRoute.enabled` | `false` | Enable Gateway API HTTPRoute (recommended). |
| `httpRoute.parentRefs` | `[]` | **Required if httpRoute.enabled.** Gateway parentRefs (`name`, `namespace`, `sectionName`). |
| `httpRoute.hostnames` | `[]` | Hostnames the HTTPRoute will match. |
| `httpRoute.rules` | `[PathPrefix /]` | Routing rules. |
| `ingress.enabled` | `false` | Enable classic Ingress. |
| `ingress.className` | `""` | IngressClass name. |

### Storage

| Key | Default | Description |
|-----|---------|-------------|
| `backupStorage.size` | `2Gi` | PVC size for Jellystics backup files (`/app/data`). |

### Monitoring

| Key | Default | Description |
|-----|---------|-------------|
| `serviceMonitor.enabled` | `false` | Enable Prometheus ServiceMonitor. |

## GitOps (ArgoCD, Flux)

Sync-wave annotations are included in every template:

| Wave | Resources |
|------|-----------|
| `0` | PostgreSQL Secret, PVC, Deployment, Service — ServiceAccount |
| `1` | Jellystics Deployment, Service |
| `2` | Ingress / HTTPRoute, ServiceMonitor |

ArgoCD example:

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: jellystics
  namespace: argocd
spec:
  project: default
  source:
    repoURL: https://github.com/Jellystics/jellystic-helm
    targetRevision: HEAD
    path: .
    helm:
      values: |
        jellystics:
          jwtSecret: "your-secret"
          timezone: "Europe/Paris"
        postgresql:
          password: "your-db-password"
        httpRoute:
          enabled: true
          parentRefs:
            - name: my-gateway
              namespace: gateway-system
          hostnames:
            - jellystics.example.com
  destination:
    server: https://kubernetes.default.svc
    namespace: jellystics
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    syncOptions:
      - CreateNamespace=true
```

## Prometheus / Grafana

Enable the ServiceMonitor and create a Secret with the API key:

```yaml
jellystics:
  metricsApiKey: "your-api-key"

serviceMonitor:
  enabled: true
  interval: 60s
  labels:
    release: kube-prometheus-stack   # match your Prometheus selector
  bearerTokenSecret:
    name: jellystics-metrics-token
    key: token
```

```bash
kubectl create secret generic jellystics-metrics-token \
  --from-literal=token="your-api-key" \
  -n jellystics
```

Then import the dashboard from [Jellystics-Grafana](https://github.com/Jellystics/Jellystics-Grafana).

## WebSocket

The live sessions page uses WebSocket.

**With Gateway API (HTTPRoute):** natively supported, no extra configuration needed.

**With classic Ingress:** increase timeouts on your controller. Example for ingress-nginx:

```yaml
ingress:
  annotations:
    nginx.ingress.kubernetes.io/proxy-read-timeout: "3600"
    nginx.ingress.kubernetes.io/proxy-send-timeout: "3600"
```
