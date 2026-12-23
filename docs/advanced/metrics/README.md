---
title: "Metrics"
permalink: /docs/advanced/metrics/
---
<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# Metrics

The QAIC operator exposes two kinds of metrics:

- [Operator metrics](operator.md): metrics from the operator controller, such
  as reconcile counts, errors, and durations, and the state of each
  `QAICDriver` and node. Configure them with chart values.
- [AICM metrics](aicm.md): device health and telemetry metrics from AICM on
  each QAIC node. Configure them in the `QAICClusterConfig`.

Prometheus can scrape both through a Prometheus Operator `ServiceMonitor`.

[Documentation home](../../README.md)
