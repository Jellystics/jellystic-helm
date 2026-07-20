# jellystics-helm

![Version: 0.1.1](https://img.shields.io/badge/Version-0.1.1-informational?style=flat-square) ![Type: application](https://img.shields.io/badge/Type-application-informational?style=flat-square) ![AppVersion: v1.0.0](https://img.shields.io/badge/AppVersion-v1.0.0-informational?style=flat-square)

Jellyfin statistics tracker.

**Homepage:** <https://github.com/Jellystics/Jellystics>

## Maintainers

| Name | Url |
| ---- | --- |
| Jellystics | <https://github.com/Jellystics> |

## Source Code

* <https://github.com/Jellystics/Jellystics>
* <https://github.com/Jellystics/jellystic-helm>

## Install

```bash
helm repo add jellystics https://jellystics.github.io/jellystic-helm
helm repo update
helm install jellystics jellystics/jellystics \
  --namespace jellystics \
  --create-namespace \
  --set jellystics.jwtSecret="$(openssl rand -hex 32)" \
  --set postgresql.password="$(openssl rand -hex 16)"
```

## Values

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| `jellystics.jwtSecret` | string | `""` | **Required.** JWT signing secret. |
| `jellystics.timezone` | string | `UTC` | Timezone (e.g. `Europe/Paris`). |
| `jellystics.metricsApiKey` | string | `""` | Pre-seeds an API key for `/metrics`. Required with `disableDashboard: true`. |
| `jellystics.disableDashboard` | bool | `false` | Serve only API + `/metrics`, no frontend. |
| `jellystics.existingSecret` | string | `""` | Use an existing Secret. Must contain `JWT_SECRET`. |
| `postgresql.enabled` | bool | `true` | Deploy bundled PostgreSQL 18 pod. |
| `postgresql.password` | string | `""` | **Required when postgresql.enabled=true.** |
| `postgresql.username` | string | `jellystics` | |
| `postgresql.database` | string | `jellystics` | |
| `postgresql.image` | string | `postgres:18.1` | |
| `postgresql.storage.size` | string | `10Gi` | PVC size for PostgreSQL data. |
| `externalDatabase.host` | string | `""` | **Required when postgresql.enabled=false.** |
| `externalDatabase.port` | int | `5432` | |
| `externalDatabase.username` | string | `jellystics` | |
| `externalDatabase.password` | string | `""` | |
| `externalDatabase.database` | string | `jellystics` | |
| `backupStorage.size` | string | `2Gi` | PVC size for Jellystics backup files. |
| `httpRoute.enabled` | bool | `false` | Enable Gateway API HTTPRoute. |
| `httpRoute.parentRefs` | list | `[]` | Gateway parentRefs (`name`, `namespace`, `sectionName`). |
| `httpRoute.hostnames` | list | `[]` | Hostnames to match. |
| `ingress.enabled` | bool | `false` | Enable classic Ingress. |
| `ingress.className` | string | `""` | IngressClass name. |
| `serviceMonitor.enabled` | bool | `false` | Enable Prometheus ServiceMonitor. |
| `resources` | object | `{}` | |
| `nodeSelector` | object | `{}` | |
| `tolerations` | list | `[]` | |
| `affinity` | object | `{}` | |
