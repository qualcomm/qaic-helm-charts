{{/*
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
*/}}
{{- define "qaic-operator.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "qaic-operator.fullname" -}}
{{- if .Values.fullnameOverride -}}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- if contains $name .Release.Name -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{- define "qaic-operator.labels" -}}
app.kubernetes.io/name: {{ include "qaic-operator.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version }}
{{- end -}}

{{- define "qaic-operator.selectorLabels" -}}
app.kubernetes.io/name: {{ include "qaic-operator.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- with .Values.selectorLabels }}
{{ toYaml . }}
{{- end }}
{{- end -}}

{{- define "qaic-operator.imageRepository" -}}
{{- if .Values.image.repository -}}
{{- .Values.image.repository -}}
{{- else if or (eq .Chart.AppVersion "latest") (hasPrefix "pr-" .Chart.AppVersion) (hasPrefix "sha-" .Chart.AppVersion) -}}
ghcr.io/qualcomm/qaic-operator-dev
{{- else -}}
ghcr.io/qualcomm/qaic-operator
{{- end -}}
{{- end -}}

{{/*
Select the DRA image name that corresponds to the image tags published by CI.
Keep this release/dev rule in sync with image_repository_suffix in the
release-coordinates job in qaic-k8s .github/workflows/ci.yml.
*/}}
{{- define "qaic-operator.draImage" -}}
{{- if .Values.draImage -}}
{{- .Values.draImage -}}
{{- else if or (eq .Chart.AppVersion "latest") (hasPrefix "pr-" .Chart.AppVersion) (hasPrefix "sha-" .Chart.AppVersion) -}}
qaic-dra-driver-dev
{{- else -}}
qaic-dra-driver
{{- end -}}
{{- end -}}

{{- define "qaic-operator.clusterRoleName" -}}
qaic-operator-role
{{- end -}}
