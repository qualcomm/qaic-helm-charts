---
title: "Install the QAIC operator"
---
<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# Install the QAIC operator

Install the QAIC operator chart and create the QAIC resources on this page.
When you are done, the operator runs the DRA driver on each QAIC node, and the
nodes publish their accelerators for workloads. Then run a workload from the
[quickstart](quickstart.md).

This page uses the QAIC driver that is already installed on your nodes. The
operator prepares those nodes, and the scheduler allocates their accelerators
to pods that request them.

## Before you begin

You need:

- Kubernetes 1.33 or later, with containerd 2.0 or later, and cluster-admin
  access. The quickstart requests accelerators as DRA extended resources,
  which needs Kubernetes 1.36 or later.
- Linux `amd64` nodes with Qualcomm Cloud AI accelerators and the QAIC driver
  installed from the Cloud AI Platform SDK. See the
  [Cloud AI SDK installation guide](https://qualcomm.github.io/cloud-ai-sdk-pages/latest/Getting-Started/Installation/).
- Helm 3 or later.

Check the cluster before you change it:

```sh
kubectl version
kubectl get nodes -o wide
```

## Install the chart

Charts are published to a Helm repository hosted on GitHub Pages. Add the
repository, then install the chart with its bundled Node Feature Discovery
(NFD), which finds the nodes that have QAIC accelerators:

```sh
helm repo add qaic https://qualcomm.github.io/qaic-helm-charts
helm repo update
helm install qaic-operator \
  qaic/qaic-operator \
  --version 0.3.1 \
  --namespace qaic-operator-system --create-namespace \
  --set node-feature-discovery.enabled=true
```

If the cluster already runs NFD, leave out
`--set node-feature-discovery.enabled=true` and configure the existing NFD as
described in [Update an existing NFD installation](advanced/nfd.md#update-an-existing-nfd-installation).

Check that the operator is running and that both QAIC CRDs are installed:

```sh
kubectl get deployment --namespace qaic-operator-system
kubectl get pods --namespace qaic-operator-system
kubectl get crd qaicclusterconfigs.qaic.qualcomm.com qaicdrivers.qaic.qualcomm.com
```

The manager pod should be `Running`, and both CRDs should report
`Established=True`. If a CRD is missing, fix the chart installation before you
create any QAIC resource.

The chart does not create any QAIC resources. You create them in the next
steps.

## Create the QAIC resources

The operator uses two cluster-scoped resources, `QAICClusterConfig` and
`QAICDriver`. Both use the `qaic.qualcomm.com/v1alpha1` API and have no
`metadata.namespace`. See the [resource model](resource-model.md) for how they
work together.

To see the fields that the API server accepts:

```sh
kubectl api-resources --api-group=qaic.qualcomm.com
kubectl explain qaicclusterconfig.spec --recursive
kubectl explain qaicdriver.spec --recursive
```

The API server validates both resources when you apply them. It rejects an
invalid spec and shows the reason. It accepts fields that are not implemented,
but `kubectl` shows a warning for each of them.

### Set the cluster-wide policy

Save the following as `qaic-cluster-config.yaml`:

```yaml
apiVersion: qaic.qualcomm.com/v1alpha1
kind: QAICClusterConfig
metadata:
  name: cluster
spec:
  enrollment:
    mode: Auto
  exposure:
    mode: DRA
    draDriver:
      mode: Managed
```

The resource must be named `cluster`. Fields you leave out keep their
defaults. With `enrollment.mode: Auto`, the operator gives NFD a rule that
labels each node with a QAIC accelerator
`qaic.qualcomm.com/device.present=true`.

The `exposure` block in `QAICClusterConfig` is a default for all pools. A
`QAICDriver` that sets `spec.exposure` replaces the full block. The
`draDriver.deviceClasses` list is cluster-wide and is valid only in
`QAICClusterConfig`.

To taint individual DRA devices, set `exposure.draDriver.deviceTaints` to a
list of up to 64 objects. Each object has `device` and `key`, an optional
`value`, and `effect` set to `NoSchedule` or `NoExecute`. Without `nodeName`,
the taint applies to the device on all nodes. With `nodeName`, the taint
applies only on that node. For example:

```yaml
deviceTaints:
- device: accel1
  key: qaic.qualcomm.com/maintenance
  effect: NoSchedule
- device: accel2
  nodeName: worker-1
  key: qaic.qualcomm.com/maintenance
  effect: NoSchedule
```

### Create a driver pool

Create a driver pool for the nodes that NFD labels. Save the following as
`qaic-driver.yaml`:

```yaml
apiVersion: qaic.qualcomm.com/v1alpha1
kind: QAICDriver
metadata:
  name: qaic
spec:
  nodeSelector:
    qaic.qualcomm.com/device.present: "true"
```

If NFD later stops reporting the accelerator on a node, NFD removes the label,
and the node leaves the pool until the label returns.

Each node must match only one `QAICDriver`. If a node matches more than one
pool, each of these pools reports `Conflicted=True`, and no pool changes that
node until you correct the selectors or the node labels. Only one pool can use
automatic enrollment.

### Apply the resources

Apply both resources and check the pool:

```sh
kubectl apply -f qaic-cluster-config.yaml -f qaic-driver.yaml
kubectl get nodes -l qaic.qualcomm.com/device.present=true
kubectl get qaicdriver qaic
kubectl get qaicdriver qaic \
  -o jsonpath='{range .status.conditions[*]}{.type}={.status} {.reason}: {.message}{"\n"}{end}'
kubectl get resourceslices
```

NFD usually labels the QAIC nodes within a minute. The pool is ready for
workloads when `HostSetupReady` and `ExposureReady` are `True` and each QAIC
node publishes a `ResourceSlice`. The `Discovery` condition reports how many
nodes NFD found.

If the pool does not become ready, check its events and see
[Troubleshooting](troubleshooting.md):

```sh
kubectl get events --field-selector involvedObject.kind=QAICDriver
```

### Without NFD

To run without NFD, install the chart without
`--set node-feature-discovery.enabled=true`, leave out the `enrollment` block
in `qaic-cluster-config.yaml`, and label each QAIC node yourself:

```sh
kubectl label node <node> qaic.qualcomm.com/device.present=true
```

## Uninstall the operator

Delete the workloads that use QAIC accelerators and the QAIC resources first,
then remove the chart release:

```sh
kubectl delete -f qaic-driver.yaml -f qaic-cluster-config.yaml
helm uninstall qaic-operator --namespace qaic-operator-system
```

Helm does not delete the QAIC CRDs. To remove them as well:

```sh
kubectl delete crd qaicclusterconfigs.qaic.qualcomm.com qaicdrivers.qaic.qualcomm.com
```

## Next steps

- Run a workload from the [quickstart](quickstart.md).
- See [Expose devices with DRA](dra-driver.md) for device publication and
  allocation.
- To upgrade an existing release and its CRDs, see [Upgrade](upgrade.md).

## Advanced

- [Operator-managed driver installation with KMM](advanced/kmm.md): let the
  operator build and load the QAIC kernel modules and firmware instead of
  using a driver installed on the host.
- [Node Feature Discovery (NFD)](advanced/nfd.md): use your own NFD
  installation, and the labels that the QAIC rule adds.

[Documentation home](README.md)
