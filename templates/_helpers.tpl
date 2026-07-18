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
PostgreSQL password.
*/}}
{{- define "jellystics.dbPassword" -}}
{{- if .Values.postgresql.enabled -}}
{{- required "postgresql.password is required" .Values.postgresql.password }}
{{- else -}}
{{- required "externalDatabase.password is required when postgresql.enabled=false" .Values.externalDatabase.password }}
{{- end }}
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
