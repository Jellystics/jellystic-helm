# jellystics-helm

Helm chart for [Jellystics](https://github.com/Jellystics/Jellystics) — Jellyfin statistics tracker.

Uses [CloudNativePG](https://cloudnative-pg.io) for PostgreSQL.

## Prerequisites

- Kubernetes 1.25+
- Helm 3.x
- [CloudNativePG operator](https://cloudnative-pg.io/docs/installation/) installed on the cluster

## Install

```bash
helm install jellystics . \
  --namespace jellystics \
  --create-namespace \
  --set jellystics.jwtSecret="your-random-secret" \
  --set jellystics.timezone="Europe/Paris"
```

With Gateway API (recommended — Cilium, Envoy Gateway, Traefik v3, etc.):

```bash
helm install jellystics . \
  --namespace jellystics \
  --create-namespace \
  --set jellystics.jwtSecret="your-random-secret" \
  --set jellystics.timezone="Europe/Paris" \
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
  --set jellystics.jwtSecret="your-random-secret" \
  --set jellystics.timezone="Europe/Paris" \
  --set ingress.enabled=true \
  --set ingress.className=traefik \
  --set ingress.hosts[0].host=jellystics.example.com \
  --set ingress.hosts[0].paths[0].path=/ \
  --set ingress.hosts[0].paths[0].pathType=Prefix
```

## Values

| Key | Default | Description |
|-----|---------|-------------|
| `jellystics.jwtSecret` | `""` | **Required.** JWT signing secret. |
| `jellystics.timezone` | `UTC` | Timezone (e.g. `Europe/Paris`). |
| `jellystics.metricsApiKey` | `""` | Pre-seeds an API key for `/metrics`. Required with `disableDashboard: true`. |
| `jellystics.disableDashboard` | `false` | Serve only API + `/metrics`, no frontend. |
| `jellystics.existingSecret` | `""` | Use an existing Secret instead of creating one. Must contain `JWT_SECRET`. |
| `database.instances` | `1` | Number of PostgreSQL instances in the CNPG cluster. |
| `database.storage.size` | `10Gi` | PostgreSQL PVC size. |
| `backupStorage.size` | `2Gi` | PVC size for Jellystics backup files. |
| `httpRoute.enabled` | `false` | Enable Gateway API HTTPRoute (preferred). |
| `httpRoute.parentRefs` | `[]` | **Required if httpRoute.enabled.** List of Gateway parentRefs (`name`, `namespace`, `sectionName`). |
| `httpRoute.hostnames` | `[]` | Hostnames the HTTPRoute will match. |
| `httpRoute.rules` | `[PathPrefix /]` | Routing rules with path matches. |
| `ingress.enabled` | `false` | Enable classic Ingress (fallback for older clusters). |
| `serviceMonitor.enabled` | `false` | Enable Prometheus ServiceMonitor. |

## GitOps (ArgoCD, Flux)

Le chart est compatible GitOps. Les sync-waves sont déjà annotées dans chaque template :

| Wave | Ressources |
|------|-----------|
| `0` | CNPG Cluster, Secret, PVC, ServiceAccount |
| `1` | Deployment, Service (attend que CNPG soit healthy) |
| `2` | Ingress / HTTPRoute, ServiceMonitor |

ArgoCD attend automatiquement que le CNPG Cluster soit en état `Ready` (health check intégré) avant de passer à la wave 1 — le pod ne démarre donc jamais avant que le secret `{cluster}-app` soit créé.

Exemple d'`Application` ArgoCD :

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
        httpRoute:
          enabled: true
          gatewayName: my-gateway
          hostnames:
            - jellystics.example.com
  destination:
    server: https://kubernetes.default.svc
    namespace: jellystics
  ignoreDifferences:
    - group: postgresql.cnpg.io
      kind: Cluster
      jsonPointers:
        - /spec/instances
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    syncOptions:
      - CreateNamespace=true
```

> **Prérequis** : l'opérateur CNPG doit être installé séparément (dans son propre `Application`) avec `sync-wave: "-1"` pour être prêt avant Jellystics.

## Prometheus / Grafana

Enable the ServiceMonitor and create a Secret with the API key:

```yaml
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

**With Gateway API (HTTPRoute):** WebSocket is natively supported — no extra configuration needed.

**With classic Ingress:** configure the timeout on your controller. Example for ingress-nginx:

```yaml
ingress:
  annotations:
    nginx.ingress.kubernetes.io/proxy-read-timeout: "3600"
    nginx.ingress.kubernetes.io/proxy-send-timeout: "3600"
```

> Note: `kubernetes.io/ingress.class` annotation is deprecated — use `ingress.className` (the chart already sets `spec.ingressClassName` correctly).
