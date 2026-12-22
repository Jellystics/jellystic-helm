{{/*
Expand the name of the chart.
*/}}
{{- define "jellystics.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "jellystics.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Chart label.
*/}}
{{- define "jellystics.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels.
*/}}
{{- define "jellystics.labels" -}}
helm.sh/chart: {{ include "jellystics.chart" . }}
{{ include "jellystics.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels.
*/}}
{{- define "jellystics.selectorLabels" -}}
app.kubernetes.io/name: {{ include "jellystics.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
ServiceAccount name.
*/}}
{{- define "jellystics.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "jellystics.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
PostgreSQL hostname.
*/}}
{{- define "jellystics.dbHost" -}}
{{- if .Values.postgresql.enabled -}}
{{- printf "%s-postgresql" (include "jellystics.fullname" .) }}
{{- else -}}
{{- required "externalDatabase.host is required when postgresql.enabled=false" .Values.externalDatabase.host }}
{{- end }}
{{- end }}

{{/*
PostgreSQL port.
*/}}
{{- define "jellystics.dbPort" -}}
{{- if .Values.postgresql.enabled -}}
5432
{{- else -}}
{{- .Values.externalDatabase.port | toString }}
{{- end }}
{{- end }}

{{/*
PostgreSQL username.
*/}}
{{- define "jellystics.dbUser" -}}
{{- if .Values.postgresql.enabled -}}
{{- .Values.postgresql.username }}
{{- else -}}
{{- .Values.externalDatabase.username }}
{{- end }}
{{- end }}

{{/*
Name of the secret holding the PostgreSQL password the app connects with.
With an external database, postgresql.existingSecret is still honoured as a
last resort: chart 0.1.x read it even when postgresql.enabled was false.
*/}}
{{- define "jellystics.postgresSecretName" -}}
{{- if .Values.postgresql.enabled -}}
{{- .Values.postgresql.existingSecret | default (printf "%s-postgresql" (include "jellystics.fullname" .)) }}
{{- else if .Values.externalDatabase.existingSecret -}}
{{- .Values.externalDatabase.existingSecret }}
{{- else if .Values.externalDatabase.password -}}
{{- printf "%s-external-db" (include "jellystics.fullname" .) }}
{{- else -}}
{{- required "externalDatabase.password or externalDatabase.existingSecret is required when postgresql.enabled=false" .Values.postgresql.existingSecret }}
{{- end }}
{{- end }}

{{/*
Key of the password inside that secret.
*/}}
{{- define "jellystics.postgresPasswordKey" -}}
{{- if and (not .Values.postgresql.enabled) .Values.externalDatabase.existingSecret -}}
{{- .Values.externalDatabase.existingSecretPasswordKey | default "POSTGRES_PASSWORD" }}
{{- else -}}
POSTGRES_PASSWORD
{{- end }}
{{- end }}

{{/*
DATABASE_URL for an external database that needs TLS. The app otherwise builds
its own connection string, with sslmode=disable. TimeZone=UTC matches what the
app sets there. The kubelet expands $(POSTGRES_PASSWORD).
*/}}
{{- define "jellystics.databaseUrl" -}}
{{- $sslmode := .Values.externalDatabase.sslmode -}}
{{- if not (has $sslmode (list "allow" "prefer" "require" "verify-ca" "verify-full")) -}}
{{- fail (printf "externalDatabase.sslmode must be one of disable, allow, prefer, require, verify-ca, verify-full (got %q)" $sslmode) -}}
{{- end -}}
{{- printf "host=%s port=%s user='%s' password='$(POSTGRES_PASSWORD)' dbname='%s' sslmode=%s TimeZone=UTC" (include "jellystics.dbHost" .) (include "jellystics.dbPort" .) (include "jellystics.dbUser" .) (include "jellystics.dbName" .) $sslmode }}
{{- end }}

{{/*
PostgreSQL database name.
*/}}
{{- define "jellystics.dbName" -}}
{{- if .Values.postgresql.enabled -}}
{{- .Values.postgresql.database }}
{{- else -}}
{{- .Values.externalDatabase.database }}
{{- end }}
{{- end }}

{{/*
Name of the Jellystics app secret (JWT + metrics key).
*/}}
{{- define "jellystics.secretName" -}}
{{- if .Values.jellystics.existingSecret }}
{{- .Values.jellystics.existingSecret }}
{{- else }}
{{- printf "%s-config" (include "jellystics.fullname" .) }}
{{- end }}
{{- end }}

{{/*
Image tag — fallback to Chart.AppVersion.
*/}}
{{- define "jellystics.imageTag" -}}
{{- .Values.image.tag | default .Chart.AppVersion }}
{{- end }}
