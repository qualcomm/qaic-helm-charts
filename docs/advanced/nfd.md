---
title: "Node Feature Discovery (NFD)"
---
<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# Node Feature Discovery (NFD)

[Node Feature Discovery (NFD)](https://kubernetes-sigs.github.io/node-feature-discovery/)
is a Kubernetes SIGs project that detects the hardware and operating system
features of each node and publishes them as node labels.

The QAIC operator uses NFD for automatic enrollment, when
`enrollment.mode` is `Auto`. NFD is not needed when you label the QAIC nodes
yourself and select them with `spec.nodeSelector`.

## How NFD fits into QAIC

Automatic enrollment works like this:

1. You set `enrollment.mode: Auto` in the `QAICClusterConfig` or in one
   `QAICDriver`.
2. The operator creates a `NodeFeatureRule` for that driver pool.
3. The NFD workers collect hardware and kernel features from each node.
4. The NFD master evaluates the rule and adds QAIC labels such as
   `qaic.qualcomm.com/device.present=true` to the matching nodes.
5. The pool selects the labeled nodes through its `spec.nodeSelector`.
6. Host setup prepares each selected node, and the DRA driver publishes and
   allocates its QAIC devices.

The operator deletes the `NodeFeatureRule` when no pool uses automatic
enrollment.

## Choose an NFD installation

- **Bundled subchart:** install the `qaic-operator` chart with
  `--set node-feature-discovery.enabled=true`, as in the
  [installation](../install.md). The subchart is already configured for QAIC
  and runs in the `node-feature-discovery` namespace.
- **Existing NFD:** if the cluster already runs NFD, do not install a second
  one. Add the QAIC settings to it, as described in
  [Update an existing NFD installation](#update-an-existing-nfd-installation).
- **Separate NFD:** to manage NFD independently of the QAIC chart, install the
  upstream chart as described in
  [Install upstream NFD](#install-upstream-nfd).

## QAIC settings for NFD

NFD needs these settings to discover QAIC nodes. The bundled subchart already
uses them. Save them as `nfd-qaic-values.yaml`:

```yaml
master:
  config:
    extraLabelNs:
      - qaic.qualcomm.com
worker:
  config:
    sources:
      pci:
        deviceClassWhitelist:
          - "03"
          - "0b40"
          - "12"
          - "ff00"
      kernel:
        configOpts:
          - NO_HZ
          - NO_HZ_IDLE
          - NO_HZ_FULL
          - PREEMPT
          - DRM_ACCEL_QAIC
          - MHI_BUS
          - QRTR
```

- `extraLabelNs` allows labels in the `qaic.qualcomm.com` namespace.
- PCI class `ff00` includes cards that are still in the Secondary Boot Loader
  (SBL) pre-boot state. Class `12` includes cards that have booted.
- The kernel options keep the upstream defaults and add the options that the
  QAIC `in-tree.*` labels use.

### Install upstream NFD

Use this procedure to install NFD yourself, in its own namespace. Review the
RBAC, host access, tolerations, and security settings of the chart before you
install it in production.

```sh
NFD_VERSION=0.19.0
helm install nfd \
  oci://registry.k8s.io/nfd/charts/node-feature-discovery \
  --version "${NFD_VERSION}" \
  --namespace node-feature-discovery --create-namespace \
  --values nfd-qaic-values.yaml
```

### Update an existing NFD installation

If NFD is already installed, do not install a second release. NFD must serve
the `nfd.k8s-sigs.io` API group, which needs NFD 0.14 or later. Merge the QAIC
settings with the existing NFD configuration, and keep the feature sources,
PCI classes, labels, scheduling, and security settings that are not related to
QAIC.

Set the existing release, namespace, and chart version, then upgrade the
release with the QAIC values:

```sh
NFD_RELEASE=<existing-nfd-release>
NFD_NAMESPACE=<existing-nfd-namespace>
NFD_VERSION=<existing-nfd-chart-version>

helm upgrade "${NFD_RELEASE}" \
  oci://registry.k8s.io/nfd/charts/node-feature-discovery \
  --namespace "${NFD_NAMESPACE}" \
  --reuse-values \
  --values nfd-qaic-values.yaml \
  --version "${NFD_VERSION}"
```

The upgrade can restart the NFD master and worker pods. After they are ready,
check the QAIC `NodeFeatureRule` and labels as described in
[Verify NFD](#verify-nfd). A healthy NFD can still miss QAIC labels if the
label namespace or the feature sources are not configured.

### Upgrades, removal, and ownership

Track the NFD chart version and its upstream release notes together with the
QAIC release. Before you remove NFD, turn off automatic enrollment, label the
QAIC nodes yourself, and check that no workload depends on NFD labels.

NFD has cluster-wide effects and needs elevated installation permissions. For
NFD failures, see the
[upstream NFD documentation](https://kubernetes-sigs.github.io/node-feature-discovery/).
For QAIC node selection or readiness failures, see
[Troubleshooting](../troubleshooting.md).

## Verify NFD

Check the release, the pods, and recent events. The bundled subchart and the
upstream installation above use the `node-feature-discovery` namespace. For an
existing NFD, use its namespace.

```sh
NFD_NAMESPACE=node-feature-discovery
helm list --all-namespaces | grep -i -E 'nfd|node-feature-discovery'
kubectl get pods -n "${NFD_NAMESPACE}"
```

An NFD worker pod must be ready on each QAIC node. After the workers are
ready, inspect the node labels:

```sh
kubectl get nodes --show-labels | grep 'feature.node.kubernetes.io/'
kubectl get nodes -l qaic.qualcomm.com/device.present=true
```

The second command lists the nodes that the QAIC rule labeled. See
[QAIC NFD labels](#qaic-nfd-labels).

### Troubleshoot missing labels

NFD labels are on nodes, not in a namespace. If no standard NFD labels are
present, check the workers before you check the QAIC rule:

```sh
kubectl get pods -n "${NFD_NAMESPACE}" -o wide
kubectl get daemonset -n "${NFD_NAMESPACE}" -o wide
kubectl describe daemonset -n "${NFD_NAMESPACE}"
kubectl get events -n "${NFD_NAMESPACE}" --sort-by=.lastTimestamp
```

If a worker is `Pending`, check its events for scheduling, taint, resource,
or Pod Security failures. If a worker restarts or is not ready, check its logs
and description:

```sh
kubectl describe pod -n "${NFD_NAMESPACE}" <nfd-worker-pod>
kubectl logs -n "${NFD_NAMESPACE}" <nfd-worker-pod> --all-containers
```

If the workers are ready but labels are missing, check that the worker
configuration enables the PCI classes of the hardware and the kernel
configuration source, as described in
[QAIC settings for NFD](#qaic-settings-for-nfd).

The operator creates the QAIC rule only when a pool uses automatic
enrollment. Check the pool, then the NFD rule and feature objects:

```sh
kubectl get qaicdriver
kubectl get nodefeaturerules
kubectl describe nodefeaturerule <driver-name>-discovery
kubectl get nodefeatures -A
```

Replace `<driver-name>` with the name of the `QAICDriver`, for example
`qaic`. Check that the node matches the hardware and kernel conditions of the
rule. A node without a supported Qualcomm PCI device does not receive
`device.present` or the labels that depend on the hardware. Check the logs of
the NFD worker and master for rule or RBAC errors.

## QAIC NFD labels

For a `QAICDriver` that uses automatic enrollment, the operator creates a
`NodeFeatureRule` named `<driver-name>-discovery`, owned by that driver. For
example, a `QAICDriver` named `qaic` produces a `NodeFeatureRule` named
`qaic-discovery`.

The rule adds labels in the `qaic.qualcomm.com/` namespace. NFD adds a label
only when the rule matches, so treat a missing label as `false`. The rule
matches Qualcomm Cloud AI PCI devices from vendor `17cb`: AIC80 `a080`,
AIC100 `a100`, or AIC200 `a110`.

| Label | Value | Meaning |
|---|---|---|
| `qaic.qualcomm.com/device.present` | `true` | The node has a supported Qualcomm Cloud AI PCI device. The device can be booted (PCI class `1200`) or in the Secondary Boot Loader (SBL) pre-boot state (class `ff00`). |
| `qaic.qualcomm.com/in-tree.qaic` | `true` | The kernel provides the in-tree QAIC driver (`DRM_ACCEL_QAIC` is built in or available as a module). |
| `qaic.qualcomm.com/in-tree.mhi` | `true` | The kernel provides in-tree MHI bus support (`MHI_BUS` is built in or available as a module). |
| `qaic.qualcomm.com/in-tree.qrtr` | `true` | The kernel provides in-tree QRTR support (`QRTR` is built in or available as a module). |
| `qaic.qualcomm.com/kernel.version` | kernel version | A copy of the NFD `kernel.version.full` value, in the QAIC label namespace. |

The `in-tree.*` labels are added only on nodes with QAIC hardware. They
describe what the kernel provides, not what is loaded.

Version 0.3.1 removes the `qaic.qualcomm.com/needs-kmm-enrollment` label. NFD
labels do not decide whether KMM enrolls a node. See
[Node checks](kmm.md#node-checks).

[Documentation home](../README.md)
