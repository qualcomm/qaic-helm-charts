---
title: "Operator metrics"
---
<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# Operator metrics

The QAIC operator controller can serve Prometheus metrics about its own work
and the resources it manages. The endpoint is disabled by default. It
includes:

- controller-runtime metrics, such as `controller_runtime_reconcile_total`,
  `controller_runtime_reconcile_errors_total`,
  `controller_runtime_reconcile_time_seconds`, and `workqueue_depth`.
- QAIC metrics, such as `qaic_driver_phase_status`,
  `qaic_driver_condition_status`, `qaic_driver_nodes`,
  `qaic_driver_reconcile_last_success_timestamp_seconds`,
  `qaic_node_lifecycle_state`, and `qaic_operator_build_info`.

These metrics describe the operator. For device health metrics, see
[AICM metrics](aicm.md).

## Enable operator metrics

Operator metrics are configured with the chart values under
`monitoring.operator`. Set `CHART_VERSION` to the chart version that is
already installed, as shown in the `CHART` column of
`helm list --namespace qaic-operator-system`. Then enable the endpoint:

```sh
helm upgrade qaic-operator \
  qaic/qaic-operator \
  --version "$CHART_VERSION" \
  --namespace qaic-operator-system \
  --reuse-values \
  --set monitoring.operator.enabled=true
```

This creates the `qaic-operator-metrics` Service on port `8443`. The endpoint
uses HTTP. To serve HTTPS with a self-signed certificate, also set
`monitoring.operator.secure=true`.

## Check operator metrics

Forward the metrics port:

```sh
kubectl -n qaic-operator-system port-forward svc/qaic-operator-metrics 8443:8443
```

In another terminal, read the metrics:

```sh
curl -s http://127.0.0.1:8443/metrics | grep -E '^(controller_runtime_reconcile_total|qaic_driver_phase_status)'
```

## Scrape the operator with Prometheus

The chart can create a `ServiceMonitor` for the operator. The QAIC operator
does not install Prometheus or the Prometheus Operator; the cluster must
already run one, such as kube-prometheus-stack. Enable the ServiceMonitor
only after the `monitoring.coreos.com` CRDs exist, or the Helm upgrade fails:

```sh
helm upgrade qaic-operator \
  qaic/qaic-operator \
  --version "$CHART_VERSION" \
  --namespace qaic-operator-system \
  --reuse-values \
  --set monitoring.operator.enabled=true \
  --set monitoring.operator.serviceMonitor.enabled=true
```

The ServiceMonitor has only the chart labels, such as
`app.kubernetes.io/name: qaic-operator`. The `serviceMonitorSelector` of your
Prometheus must select it. By default, kube-prometheus-stack selects only
ServiceMonitors labeled `release: kube-prometheus-stack`. To let it select
ServiceMonitors from other releases, upgrade it with this setting:

```sh
helm upgrade kube-prometheus-stack prometheus-community/kube-prometheus-stack \
  --namespace monitoring \
  --reuse-values \
  --set prometheus.prometheusSpec.serviceMonitorSelectorNilUsesHelmValues=false
```

Check that the ServiceMonitor exists and that Prometheus scrapes the
operator:

```sh
kubectl -n qaic-operator-system get servicemonitor qaic-operator
kubectl -n monitoring port-forward svc/kube-prometheus-stack-prometheus 9090:9090
```

In another terminal, query the scrape status. The result must have a value of
`1`:

```sh
curl -s http://127.0.0.1:9090/api/v1/query --data-urlencode 'query=up{job="qaic-operator-metrics"}'
```

[Metrics](README.md) · [Documentation home](../../README.md)
