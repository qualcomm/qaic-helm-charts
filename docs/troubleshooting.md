---
title: "Troubleshooting"
---
<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# Troubleshooting

Use this page when a QAIC installation or workload does not become ready.
Start with the first check that fails, in the order below.

## Operator manager

If the operator manager is not ready, inspect the pod and the events in
`qaic-operator-system` before you change a QAIC resource:

```sh
kubectl get deployment --namespace qaic-operator-system
kubectl get pods --namespace qaic-operator-system
kubectl get events --namespace qaic-operator-system
```

The manager deployment must be running before you can trust the status of the
QAIC resources.

## QAIC CRDs

If a QAIC CRD is missing or not established, check the chart installation and
your permissions. Check both CRDs before you apply resource YAML:

```sh
kubectl get crd qaicclusterconfigs.qaic.qualcomm.com qaicdrivers.qaic.qualcomm.com
```

The CRDs must report `Established=True`. The QAIC resources cannot work
without both CRDs.

## Node selection and discovery

If the pool selects no nodes, check the selector labels. With automatic
enrollment, check that NFD added `qaic.qualcomm.com/device.present=true` to the
QAIC nodes; see [Verify NFD](advanced/nfd.md#verify-nfd). Without NFD, check
that each QAIC node has the label that `spec.nodeSelector` of the pool uses.

Inspect the conditions and events of the pool:

```sh
kubectl get qaicdriver
kubectl get qaicdriver qaic \
  -o jsonpath='{range .status.conditions[*]}{.type}={.status} {.reason}: {.message}{"\n"}{end}'
kubectl get events --field-selector involvedObject.kind=QAICDriver
```

A `Discovery` condition with no nodes is a node selection or discovery
problem, not a DRA allocation failure.

## Rejected QAIC resources

If `kubectl apply` rejects a `QAICDriver` or `QAICClusterConfig`, read the
error message. It names the field and the rule. Correct the field and apply
the resource again. For the rules that version 0.3.1 added, see
[Fix specs that the new validation rejects](upgrade.md#fix-specs-that-the-new-validation-rejects).

## Host setup conditions

The host-setup agent reports two conditions on the `QAICDriver`:

- `HostPrereqsReady`: the `prep` init container, which loads the kernel
  modules that the QAIC driver needs.
- `HostSetupReady`: the ACS and CDI steps after the QAIC driver loads.

If either condition is `False`, check the logs of the `<driver>-host-setup`
pods in the operand namespace. The default is `qaic-operator-system`:

```sh
kubectl get pods --namespace qaic-operator-system -l app.kubernetes.io/component=host-setup
kubectl logs --namespace qaic-operator-system <host-setup-pod> --all-containers
```

## Conflicted condition

If `Conflicted=True`, check the reason:

- `OverlappingNodeSelector`: some nodes match more than one `QAICDriver`. No
  pool changes these nodes. Correct `spec.nodeSelector` or the node labels.
  `status.conflicts` shows the other pools and example nodes.
- `MultipleAutoEnrollers`: more than one `QAICDriver` uses
  `enrollment.mode: Auto`. No pool enrolls new nodes. Use `Auto` on one pool
  only.

## ResourceSlices and DeviceClasses

If no `ResourceSlice` objects are published, check that the DRA driver of the
pool is running and that `ExposureReady` is `True`. Each pool runs its DRA
driver as the `<driver>-dra` DaemonSet in its operand namespace:

```sh
kubectl get daemonset --namespace qaic-operator-system
kubectl get resourceslices
kubectl get deviceclasses
kubectl get events --namespace qaic-operator-system
```

`ResourceSlice` objects show the devices that the driver can allocate. DRA
extended resources do not appear in the node `status.allocatable`. Use the
slices and claims as the source of truth.

The driver publishes devices only after host setup writes the CDI
specification. If the slices are empty, check that `HostSetupReady` is `True`.

If the API server rejects a ResourceSlice, or the driver removes device
taints, the driver records an Event on the Node:

```sh
kubectl describe node <node>
```

Look for `ResourceSlicePublishFailed` and `DeviceTaintsDropped`. See
[Device taint limits](dra-driver.md#device-taint-limits).

## Pending resource claims

If a claim stays pending, check the claim events, the available slices, and
any topology or device taint constraints. The claim must be allocated before
the workload can start on a node with an available QAIC device:

```sh
kubectl get resourceclaims
kubectl get resourceslices -o yaml
kubectl describe pod <workload>
```

Check the claim events first, then check that the QAIC driver and the DRA
driver are ready on the target node. CDI checks cannot allocate a Kubernetes
device.

## CDI and container access

If a claim is allocated but the container cannot open a device, check the CDI
search paths of the runtime and the CDI output of the driver for the claim.
The DRA driver writes a CDI specification for each claim under `/var/run/cdi`.

Check that the CDI specifications are found and valid:

```sh
cdi specs
cdi devices
cdi validate
```

`cdi specs` shows the specifications that are found, `cdi devices` lists the
CDI device names, and `cdi validate` checks the specifications. QAIC uses
`/etc/cdi` for specifications that administrators manage and `/var/run/cdi`
for specifications that are generated at runtime. The runtime on every node
that runs QAIC workloads must see the directory.

If the claim itself is pending, go back to the pending claim checks above. Do
not install the standalone CDI generator to fix a DRA allocation problem. The
DRA driver allocates the devices and writes the CDI specification of each
claim.

## Advanced

For operator-managed driver installation with KMM, see the
[KMM troubleshooting table](advanced/kmm.md#troubleshooting). It covers these
signals:

- `HostPrereqsReady=False` with reason `ForeignDriverLoaded` or
  `ForeignDriverNotBlacklisted`: a node has a `qaic` module from another
  source, or does not blacklist it. The operator does not enroll the node and
  sets `Degraded=True` with reason `NodesForeignExcluded`. See
  [Node checks](advanced/kmm.md#node-checks).
- `Ready=False` with reason `HostSetupRequired`: the driver is managed, but
  `hostSetup.enabled` is `false`. Enable host setup.
- `Ready=False` with reason `KMMBuildFailed`: a module image build failed.
  `kubectl get qaicdriver qaic -o jsonpath='{.status.buildFailures}'` shows the
  reason and up to five affected kernel versions.

[Documentation home](README.md)
