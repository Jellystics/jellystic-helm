# jellystics-helm

![Version: 0.2.0](https://img.shields.io/badge/Version-0.2.0-informational?style=flat-square) ![Type: application](https://img.shields.io/badge/Type-application-informational?style=flat-square) ![AppVersion: v1.8.0](https://img.shields.io/badge/AppVersion-v1.8.0-informational?style=flat-square)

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

Keep both values: you need them again if you reinstall on the same volumes.

## Upgrading from 0.1.x

Take a backup of the database first: the app goes from v1.0.0 to v1.8.0 and migrates its schema on start.

```bash
helm repo update
helm upgrade jellystics jellystics/jellystics --namespace jellystics --reset-then-reuse-values
```

* Do not use `--reuse-values`: it keeps the chart 0.1.x defaults (`postgres:18.1`, rolling updates).
  Also drop `image.tag`, `postgresql.image` or `deploymentStrategy` from your values if you only copied the old defaults.
* The app and PostgreSQL now use the `Recreate` strategy, so there is a short downtime while pods are replaced.
  If the upgrade fails with `spec.strategy.rollingUpdate: Forbidden` (possible with server-side apply), remove the
  field and run the upgrade again, once per deployment:

  ```bash
  kubectl -n jellystics patch deployment jellystics --type=json -p='[{"op":"remove","path":"/spec/strategy/rollingUpdate"}]'
  kubectl -n jellystics patch deployment jellystics-postgresql --type=json -p='[{"op":"remove","path":"/spec/strategy/rollingUpdate"}]'
  ```

* PostgreSQL moves from 18.1 to 18.7 on the same data directory. Read the
  [release notes](https://www.postgresql.org/docs/release/18.7/): some indexes may need a `REINDEX`.
* You have to sign in to the dashboard again.
* With `postgresql.existingSecret`, the app now reads `POSTGRES_USER` and `POSTGRES_DB` from that Secret, which
  therefore needs all three keys.
* With `jellystics.existingSecret`, a `METRICS_API_KEY` in that Secret is now used.
* With an external database, set `externalDatabase.password` or `externalDatabase.existingSecret`. If you had created
  the Secret `<release>-postgresql` by hand as a workaround, set `externalDatabase.existingSecret` to its name.

## External database

```yaml
postgresql:
  enabled: false
externalDatabase:
  host: db.example.com
  username: jellystics
  database: jellystics
  existingSecret: jellystics-database   # or password: "..."
  existingSecretPasswordKey: password
  sslmode: require
```

With `sslmode` other than `disable`, the password must not contain `'` or `\`. `verify-ca` and `verify-full` only
work with a certificate signed by a public CA.

## Metrics

`/metrics` always requires an API key. To let the Prometheus Operator scrape it with a key the chart provides:

```yaml
jellystics:
  metricsApiKey: "a-long-random-key"
serviceMonitor:
  enabled: true
  labels:
    release: kube-prometheus-stack
```

If `serviceMonitor.namespace` is not the release namespace, create a Secret holding the key in that namespace and set
`serviceMonitor.bearerTokenSecret`.

## Uninstall

`helm uninstall` keeps the two volume claims (database and backups). Delete them by hand to erase the data:

```bash
kubectl -n jellystics delete pvc jellystics-backup jellystics-postgresql
```

A new install with the same release name and namespace reuses them. Pass the same `postgresql.password` as before:
PostgreSQL only applies it when it creates the database.

## Values

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| `jellystics.jwtSecret` | string | `""` | **Required** unless `jellystics.existingSecret` is set. JWT signing secret. |
| `jellystics.timezone` | string | `UTC` | Timezone (e.g. `Europe/Paris`). |
| `jellystics.metricsApiKey` | string | `""` | Pre-seeds an API key for `/metrics`. Required with `disableDashboard: true`. |
| `jellystics.disableDashboard` | bool | `false` | Serve only API + `/metrics`, no frontend. |
| `jellystics.existingSecret` | string | `""` | Use an existing Secret. Must contain `JWT_SECRET`, may contain `METRICS_API_KEY`. |
| `deploymentStrategy` | object | `{}` | Strategy of the app Deployment. `Recreate` when empty. |
| `postgresql.enabled` | bool | `true` | Deploy bundled PostgreSQL 18 pod. |
| `postgresql.password` | string | `""` | **Required** with the bundled PostgreSQL, unless `postgresql.existingSecret` is set. |
| `postgresql.username` | string | `jellystics` | |
| `postgresql.database` | string | `jellystics` | |
| `postgresql.existingSecret` | string | `""` | Secret with `POSTGRES_USER`, `POSTGRES_PASSWORD` and `POSTGRES_DB`. |
| `postgresql.image` | string | `postgres:18.7` | |
| `postgresql.shmSize` | string | `1Gi` | Size limit of the in-memory `/dev/shm`. Empty for the container default. |
| `postgresql.podSecurityContext` | object | seccomp `RuntimeDefault` | |
| `postgresql.securityContext` | object | no privilege escalation | |
| `postgresql.storage.size` | string | `10Gi` | PVC size for PostgreSQL data. |
| `postgresql.storage.storageClass` | string | `""` | |
| `postgresql.storage.keepOnUninstall` | bool | `true` | Keep the database volume. |
| `externalDatabase.host` | string | `""` | **Required when postgresql.enabled=false.** |
| `externalDatabase.port` | int | `5432` | |
| `externalDatabase.username` | string | `jellystics` | |
| `externalDatabase.password` | string | `""` | Required when `externalDatabase.existingSecret` is empty. |
| `externalDatabase.database` | string | `jellystics` | |
| `externalDatabase.existingSecret` | string | `""` | Secret holding the password. |
| `externalDatabase.existingSecretPasswordKey` | string | `POSTGRES_PASSWORD` | |
| `externalDatabase.sslmode` | string | `disable` | `disable`, `allow`, `prefer`, `require`, `verify-ca` or `verify-full`. |
| `backupStorage.size` | string | `2Gi` | PVC size for Jellystics backup files. |
| `backupStorage.storageClass` | string | `""` | |
| `backupStorage.keepOnUninstall` | bool | `true` | Keep the backup volume. |
| `podSecurityContext` | object | seccomp `RuntimeDefault` | |
| `securityContext` | object | no privilege escalation | |
| `httpRoute.enabled` | bool | `false` | Enable Gateway API HTTPRoute. |
| `httpRoute.parentRefs` | list | `[]` | Gateway parentRefs (`name`, `namespace`, `sectionName`). |
| `httpRoute.hostnames` | list | `[]` | Hostnames to match. |
| `ingress.enabled` | bool | `false` | Enable classic Ingress. |
| `ingress.className` | string | `""` | IngressClass name. |
| `serviceMonitor.enabled` | bool | `false` | Enable Prometheus ServiceMonitor. |
| `serviceMonitor.namespace` | string | release namespace | |
| `serviceMonitor.bearerTokenSecret` | object | `{name: "", key: token}` | Secret holding the API key. |
| `resources` | object | `{}` | |
| `nodeSelector` | object | `{}` | |
| `tolerations` | list | `[]` | |
| `affinity` | object | `{}` | |
