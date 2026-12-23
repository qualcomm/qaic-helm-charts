---
title: "QAIC resource model"
---
<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# QAIC resource model

The QAIC Kubernetes integration uses two cluster-scoped custom resources. The
QAIC operator reconciles them and prepares the selected nodes for device
exposure and allocation:

- `QAICClusterConfig` defines cluster-wide defaults and policy.
- `QAICDriver` describes a named driver pool, including how it selects its
  nodes.

Both resources use the `qaic.qualcomm.com/v1alpha1` API. Because they are
cluster-scoped, they have no `metadata.namespace`. For the steps that create
them, see the [installation](install.md).

## Cluster identity and resource names

A cluster has at most one `QAICClusterConfig`, and it must be named `cluster`.
It is optional: without it, the operator uses the defaults.

Each `QAICDriver` is a named node pool. Use its name to list or inspect the
pool. Different names are different pools.

## Cluster defaults and driver blocks

The cluster configuration supplies defaults for `hostSetup`, `exposure`,
`monitoring`, `validation`, `operands`, and `rollout`. When a `QAICDriver`
sets one of these blocks, the driver owns the complete block. Inheritance is
per block, not per field, so a partial block in a driver does not merge with
the cluster default. The `exposure` block includes the DRA driver settings.
The `exposure.draDriver.deviceClasses` list is cluster-wide and is valid only
in `QAICClusterConfig`.

Each node must match only one `QAICDriver`. A node that matches more than one
pool is `Conflicted`, and no pool changes it.

Enrollment has a separate rule. When `QAICClusterConfig.spec.enrollment.mode`
is set, that value applies to every driver. Leave out the cluster-level
enrollment mode when each driver chooses its own enrollment mode.

## Ownership across components

The components have separate responsibilities:

- The QAIC operator reconciles `QAICClusterConfig` and `QAICDriver`, prepares
  the selected nodes, and reports the status of the configuration and of each
  pool.
- The QAIC kernel driver comes from the Platform SDK installed on each node.
- NFD labels the nodes that have QAIC accelerators, when a pool uses automatic
  enrollment.
- The DRA driver publishes QAIC devices, allocates claims, and creates the CDI
  data that the container runtime uses. It does not install the QAIC kernel
  driver. The operator runs one DRA driver for each `QAICDriver` pool.
- CDI describes the allocated device to the runtime and adds it to the OCI
  specification of the container. CDI does not schedule or allocate QAIC
  devices.

## How a device reaches a workload

The operator uses the resource model to select and prepare nodes. The QAIC
kernel driver on each node makes the devices available. The DRA driver then
publishes the devices and allocates them to claims. Finally, CDI makes the
allocated device available inside the container of the workload. A CDI entry
alone does not prove that Kubernetes allocated a device or that the kernel
module is loaded.

## Advanced

With [operator-managed driver installation](advanced/kmm.md), a `QAICDriver`
sets `spec.stack.driver`, and Kernel Module Management (KMM) installs the QAIC
kernel modules and firmware on the selected nodes instead of the Platform SDK.
KMM does not allocate devices or add CDI devices.

[Documentation home](README.md)
