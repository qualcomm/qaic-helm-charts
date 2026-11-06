# Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
# SPDX-License-Identifier: LICENSE-TBD
# qaic-helm-charts Makefile. Run `make help` for the target list.

CHART ?= qaic-operator
CHART_DIR := charts/$(CHART)
DIST_DIR ?= dist
OCI_REGISTRY ?= ghcr.io/PLACEHOLDER/charts
NFD_HELM_REPOSITORY ?= https://kubernetes-sigs.github.io/node-feature-discovery/charts

CHART_VERSION = $(shell awk '$$1 == "version:" { print $$2; exit }' $(CHART_DIR)/Chart.yaml)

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

.PHONY: package
package: dependencies ## Package the chart into DIST_DIR at its Chart.yaml version.
	mkdir -p $(DIST_DIR)
	helm package $(CHART_DIR) --destination $(DIST_DIR)

.PHONY: push
push: package ## Push the packaged chart to OCI_REGISTRY (requires a prior `helm registry login`).
	helm push $(DIST_DIR)/$(CHART)-$(CHART_VERSION).tgz oci://$(OCI_REGISTRY)

.PHONY: clean
clean: ## Remove packaged charts and fetched dependencies.
	rm -rf $(DIST_DIR) charts/.upstream charts/*/charts
