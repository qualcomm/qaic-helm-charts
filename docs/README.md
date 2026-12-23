---
title: "QAIC Kubernetes documentation"
permalink: /docs/
---
<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# QAIC Kubernetes documentation

These pages describe how to run Qualcomm® Cloud AI accelerators (QAIC) on
Kubernetes with the QAIC operator. They cover chart version 0.3.1.

Start with the [installation](install.md), then run a workload from the
[quickstart](quickstart.md). The concepts pages explain how the pieces fit
together. Use the reference pages when you need chart settings or help with a
problem, and the advanced pages for other integrations and deployment paths.

## Quickstart

- [Quickstart](quickstart.md): run a pod that uses one accelerator.

## Installation

- [Install the QAIC operator](install.md)
- [Upgrade the QAIC operator](upgrade.md)

## Concepts

- [QAIC components](components.md)
- [QAIC resource model](resource-model.md)
- [Expose devices with DRA](dra-driver.md)

## DRA examples

- [DRA examples](dra-examples/README.md)
  - [Extended resources](dra-examples/extended-resources.md)
  - [Native claims](dra-examples/native-claims.md)
  - [CEL selectors](dra-examples/cel-selectors.md)
  - [Topology](dra-examples/topology.md)

## Reference

- [DRA feature matrix](dra-features.md)
- [Chart values](chart-values.md)
- [Troubleshooting](troubleshooting.md)

## Advanced

- [Native DRA claims and workloads](advanced/native-dra.md)
- [NUMA-local CPUs](advanced/cpu-numa.md)
- [Operator-managed driver installation with KMM](advanced/kmm.md)
- [QAIC CDI generator](advanced/cdi-generator.md)
- [Node Feature Discovery (NFD)](advanced/nfd.md)
- [Metrics](advanced/metrics/README.md)
  - [Operator metrics](advanced/metrics/operator.md)
  - [AICM metrics](advanced/metrics/aicm.md)

## More information

- [qaic-helm-charts on GitHub](https://github.com/qualcomm/qaic-helm-charts):
  chart source, issues, and releases.
- [Cloud AI SDK documentation](https://qualcomm.github.io/cloud-ai-sdk-pages/latest/):
  installing the QAIC driver and the Platform SDK on the nodes.
