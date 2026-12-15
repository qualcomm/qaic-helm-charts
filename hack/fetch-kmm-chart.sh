#!/usr/bin/env bash
# Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-3-Clause-Clear
# Materialize the upstream KMM chart without vendoring it in this repository.
set -euo pipefail

readonly KMM_REPOSITORY="https://github.com/kubernetes-sigs/kernel-module-management.git"
readonly KMM_REF="v2.7.0"
readonly KMM_COMMIT="2997771a268ae9d5d0635b7084ed11d074dd85f4"
readonly KMM_CHART_PATH="deployment/helm/kmm"
readonly KMM_CHART_VERSION="0.1.0"

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
destination="${repo_root}/charts/.upstream/kmm"
temporary="$(mktemp -d)"
trap 'rm -rf "${temporary}"' EXIT

git init --quiet "${temporary}/source"
git -C "${temporary}/source" remote add origin "${KMM_REPOSITORY}"
git -C "${temporary}/source" fetch --quiet --depth=1 origin "${KMM_REF}"
resolved="$(git -C "${temporary}/source" rev-parse FETCH_HEAD)"
if [[ "${resolved}" != "${KMM_COMMIT}" ]]; then
  echo "KMM ${KMM_REF} resolved to ${resolved}, expected ${KMM_COMMIT}" >&2
  exit 1
fi

rm -rf "${destination}"
mkdir -p "${destination}"
git -C "${temporary}/source" archive "${KMM_COMMIT}:${KMM_CHART_PATH}" | tar -x -C "${destination}"

name="$(awk -F ': ' '$1 == "name" { print $2; exit }' "${destination}/Chart.yaml")"
version="$(awk -F ': ' '$1 == "version" { gsub("\"", "", $2); print $2; exit }' "${destination}/Chart.yaml")"
if [[ "${name}" != "kmm" || "${version}" != "${KMM_CHART_VERSION}" ]]; then
  echo "unexpected KMM chart metadata: name=${name} version=${version}" >&2
  exit 1
fi

echo "prepared upstream KMM ${KMM_REF} (${KMM_COMMIT}) at ${destination}"
