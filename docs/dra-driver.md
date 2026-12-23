---
title: "Expose devices with DRA"
---
<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# Expose devices with DRA

Use this page after the [installation](install.md) when
`QAICClusterConfig.spec.exposure.mode` is `DRA`. The QAIC DRA driver publishes
devices through Kubernetes Dynamic Resource Allocation (DRA), makes them
available to workload claims, and writes the CDI data that the container
runtime uses.

The QAIC driver must be loaded on a node before the DRA driver can publish its
devices.

## What the DRA driver publishes

The DRA driver discovers the QAIC devices on each node and publishes them as
DRA objects:

- `ResourceSlice` objects describe the devices available for allocation,
  including their attributes and topology.
- `DeviceClass` objects describe the device classes that native claims can
  request.
- DRA extended resources expose resource names such as `qualcomm.com/qaic` to
  workloads.

A ready `QAICDriver` pool is required for device publication.

The driver waits up to two minutes for kubelet registration before it
publishes ResourceSlices. Override this startup wait with
`--registration-timeout`; `0` uses the two-minute default.

The ResourceSlices follow the CDI specification that host setup writes on the
node. The driver publishes the slices when the specification appears, updates
them when it changes, and publishes an empty pool when it is deleted.

## One DRA driver for each pool

The operator runs one DRA driver DaemonSet for each `QAICDriver`. The
DaemonSet is `<driver>-dra` in the operand namespace of the pool. Set the
driver mode in `spec.exposure.draDriver.mode`:

| Mode | Behavior |
|---|---|
| `Auto` | The operator runs the driver when `exposure.mode` is `DRA`. This is the default. |
| `Managed` | The operator always runs the driver. |
| `External` | You install and manage the DRA driver yourself. The operator does not apply or delete it. |
| `Disabled` | The driver does not run. |

The device plugin and the DRA driver cannot run for the same pool.

The operator creates the DeviceClasses and the shared `qaic-dra-driver`
ClusterRole while at least one pool runs an operator-managed DRA driver. It
deletes them when no pool does. If `draDriver.mode` is `External` in
`QAICClusterConfig`, the operator does not delete them.

## ResourceSlices and DeviceClasses

`ResourceSlice` objects are the source of truth for the devices that the
driver can allocate. DRA extended resources do not appear in the node
`status.allocatable`. Inspect the published objects with:

```sh
kubectl get resourceslices
kubectl get deviceclasses
kubectl describe resourceslice
```

Native DRA claims select devices through a `DeviceClass`. The class for one
SoC is `qaic.qualcomm.com`. Use [native claims](advanced/native-dra.md) when a
claim needs device attributes, topology constraints, or other native DRA
features.

## Extended resources

On Kubernetes 1.36 or later, a workload can request a DRA extended resource in
its resource limits:

```yaml
resources:
  limits:
    qualcomm.com/qaic: 1
```

This requests one accelerator SoC. The driver also publishes card resources
for the Ultra, Ultra Plus, AI 80 Ultra, AI 100 Ultra, and AI 200 classes.
Ultra and Ultra Plus are card classes selected by SKU, not switch groups.
There is no switch device type. The [DRA feature matrix](dra-features.md)
lists the six default classes. For workload manifests, see
[DRA examples](dra-examples/README.md).

## Requests for more than 32 devices

A ResourceClaim can contain at most 32 devices. Kubernetes puts all the DRA
extended resources of a pod into one claim, so a pod that requests more than
32 devices cannot be scheduled.

To split these requests, enable claim splitting in the chart. This needs
Kubernetes 1.36 or later:

```sh
helm upgrade qaic-operator \
  qaic/qaic-operator \
  --version 0.3.1 \
  --namespace qaic-operator-system \
  --reuse-values \
  --set splitClaims.enabled=true \
  --set 'splitClaims.namespaces={default,inference}'
```

The chart installs a MutatingAdmissionPolicy and creates
ResourceClaimTemplates in each namespace in `splitClaims.namespaces`. The
policy changes only pods in these namespaces. The default namespace list is
`["default"]`.

The policy changes `qualcomm.com/qaic` requests into claims of at most 32
devices each. For example, a request for 45 devices becomes four claims of 32,
8, 4, and 1 devices.

## Device taint limits

Kubernetes accepts at most 16 taints on one device. The driver keeps one of
these for the health taint, so the driver does not start if the configured
taints give one device more than 15 different taints on one node.

A card shows each different taint of its SoCs one time. If a card has more
than 16 different taints, the driver keeps the health taint and the strongest
effects: `NoExecute`, then `NoSchedule`. It removes the other taints and
publishes the remaining ResourceSlice.

The driver records these warning Events on the Node:

- `DeviceTaintsDropped`: the driver removed taints above the limit.
- `ResourceSlicePublishFailed`: the API server rejected a ResourceSlice.

To see these Events, use `kubectl describe node <node>`.

## CDI and allocation

The DRA driver allocates the device for a claim and writes a CDI
specification for each claim. CDI describes the allocated device to the
runtime and adds it to the OCI specification of the container. CDI does not
schedule or allocate QAIC devices.

Inspect the allocation from the claim and the workload:

```sh
kubectl get resourceclaims
kubectl describe resourceclaim
kubectl describe pod <pod-name>
kubectl get events --field-selector involvedObject.name=<pod-name>
```

An allocated claim and a running workload on a node with an available QAIC
device show that scheduling and device allocation succeeded. For extended
resources, see [DRA examples](dra-examples/README.md). For native DRA claims,
see [Native DRA claims and workloads](advanced/native-dra.md).

[Documentation home](README.md)
