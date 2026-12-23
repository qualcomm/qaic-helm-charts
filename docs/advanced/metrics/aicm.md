---
title: "AICM metrics"
---
<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# AICM metrics

The QAIC operator can expose QAIC device metrics through AICM telemetry. AICM
runs on each selected node and reports only the devices of that node. It reads
the device data from qmonitor, which runs in one of two modes:

- **Managed:** the operator runs qmonitor in a pod with host networking.
- **External:** AICM uses a qmonitor service that already runs on the host.

## Before you begin

- The QAIC operator is installed and its CRDs are current. To upgrade an
  existing release and its CRDs, see [Upgrade](../../upgrade.md).
- A `QAICClusterConfig` named `cluster` exists. See the
  [installation](../../install.md).

## Create the credentials Secret

AICM uses basic authentication. Create a Secret with the username and
password that Prometheus or another client uses to read the metrics. Replace
`CHANGE_ME` with your own password:

```sh
kubectl -n qaic-operator-system create secret generic aicm-users \
  --type=kubernetes.io/basic-auth \
  --from-literal=username=prometheus \
  --from-literal=password='CHANGE_ME'
```

## Configure the QAICClusterConfig

Merge one of the blocks below into the existing `QAICClusterConfig`, for
example with `kubectl edit qaicclusterconfig cluster`. Keep its other `spec`
fields.

### Managed qmonitor

Stop the host qmonitor service if it is active:

```sh
sudo systemctl stop qmonitor-proxy.service
```

```yaml
spec:
  monitoring:
    qmonitor:
      mode: Managed
      image:
        repo: ghcr.io/quic/cloud_ai_mgmt_qmonitor
        tag: "1.22.8.1"
    telemetry:
      enabled: true
      credentialsSecretName: aicm-users
      image:
        repo: ghcr.io/quic/cloud_ai_mgmt_aicm
        tag: "1.22.8.1"
      port: 9000
```

### External qmonitor

The host qmonitor service must be active and listen on port `62472`:

```sh
systemctl is-active qmonitor-proxy.service
```

```yaml
spec:
  monitoring:
    qmonitor:
      mode: External
      external:
        address: localhost:62472
    telemetry:
      enabled: true
      credentialsSecretName: aicm-users
      image:
        repo: ghcr.io/quic/cloud_ai_mgmt_aicm
        tag: "1.22.8.1"
      port: 9000
```

## Check AICM metrics

Check the driver conditions. `QMonitorReady` and `TelemetryReady` can stay
`Pending` for up to two minutes after the qmonitor pods are running:

```sh
kubectl -n qaic-operator-system get pod -l app.kubernetes.io/component=qmonitor
kubectl get qaicdriver qaic -o jsonpath='{range .status.conditions[*]}{.type}={.status} {.reason}{"\n"}{end}'
```

Forward the AICM port from a qmonitor pod:

```sh
POD=$(kubectl -n qaic-operator-system get pod -l app.kubernetes.io/component=qmonitor -o jsonpath='{.items[0].metadata.name}')
kubectl -n qaic-operator-system port-forward pod/"$POD" 9000:9000
```

In another terminal, read the metrics with the credentials from the Secret:

```sh
curl -u prometheus:'CHANGE_ME' http://127.0.0.1:9000/aicm/v1/health_data/prometheus_health_metrics
```

The output includes device metrics such as:

```text
health_data_mhi_id{qid="09"} 9.0
health_data_dram_total_KB{qid="09"} 3.1391744e+07
ddr_bw_byte_count_total{qid="02"} 1.64396896e+08
```

## Scrape AICM with Prometheus

With `serviceMonitor: Managed`, the operator creates a Prometheus Operator
`ServiceMonitor` named `<driver>-telemetry` in `qaic-operator-system`. It
scrapes AICM on every node with the credentials from the `aicm-users` Secret,
and adds a `node` label to each series. The QAIC operator does not install
Prometheus or the Prometheus Operator; the cluster must already run one, such
as kube-prometheus-stack.

Set `serviceMonitorLabels` to match the `serviceMonitorSelector` of your
Prometheus. By default, kube-prometheus-stack selects ServiceMonitors labeled
`release: kube-prometheus-stack`. Add these fields to the `monitoring` block of
the `QAICClusterConfig`:

```yaml
spec:
  monitoring:
    serviceMonitor: Managed
    serviceMonitorLabels:
      release: kube-prometheus-stack
```

Check that the operator applied the ServiceMonitor:

```sh
kubectl -n qaic-operator-system get servicemonitor
kubectl get qaicdriver qaic -o jsonpath='{.status.conditions[?(@.type=="ServiceMonitorReady")].reason}{"\n"}'
```

The condition reason is `Applied`. `CRDNotInstalled` means that the
`ServiceMonitor` CRD is missing.

Check that Prometheus scrapes AICM:

```sh
kubectl -n monitoring port-forward svc/kube-prometheus-stack-prometheus 9090:9090
```

In another terminal, query the scrape status. Each QAIC node must return a
value of `1`:

```sh
curl -s http://127.0.0.1:9090/api/v1/query --data-urlencode 'query=up{job="qaic-telemetry"}'
```

[Metrics](README.md) · [Documentation home](../../README.md)
