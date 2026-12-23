# Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
# SPDX-License-Identifier: BSD-3-Clause-Clear
# qaic-helm-charts Makefile. Run `make help` for the target list.

CHART ?= qaic-operator
CHART_DIR := charts/$(CHART)
DIST_DIR ?= dist
NFD_HELM_REPOSITORY ?= https://kubernetes-sigs.github.io/node-feature-discovery/charts

SHELL = /usr/bin/env bash -o pipefail
.SHELLFLAGS = -ec

.PHONY: all
all: lint

.PHONY: help
help: ## Display this help.
	@awk 'BEGIN {FS = ":.*##"; printf "\nUsage:\n  make \033[36m<target>\033[0m [CHART=qaic-operator]\n"} /^[a-zA-Z_0-9-]+:.*?##/ { printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

.PHONY: dependencies
dependencies: ## Fetch the Git-pinned upstream KMM chart and build Helm dependencies.
	./hack/fetch-kmm-chart.sh
	helm repo add node-feature-discovery $(NFD_HELM_REPOSITORY) --force-update
	helm dependency build $(CHART_DIR)

.PHONY: lint
lint: dependencies ## Lint the chart and render it with and without optional subcharts.
	helm lint $(CHART_DIR)
	helm template t $(CHART_DIR) > /dev/null
	helm template t $(CHART_DIR) --set node-feature-discovery.enabled=true > /dev/null
	helm template t $(CHART_DIR) --set kernel-module-management.enabled=true > /dev/null

.PHONY: docs-check
docs-check: ## Check the docs that are published to GitHub Pages.
	./hack/check-docs.py

.PHONY: package
package: dependencies ## Package the chart into DIST_DIR at its Chart.yaml version.
	mkdir -p $(DIST_DIR)
	helm package $(CHART_DIR) --destination $(DIST_DIR)

.PHONY: clean
clean: ## Remove packaged charts and fetched dependencies.
	rm -rf $(DIST_DIR) .cr-release-packages .cr-index charts/.upstream charts/*/charts
