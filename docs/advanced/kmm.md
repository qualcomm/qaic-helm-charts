---
title: "Operator-managed driver installation with KMM"
---
<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# Operator-managed driver installation with KMM

The [installation](../install.md) uses a QAIC driver that is
already installed on each node. Alternatively, the QAIC operator can install
and manage the QAIC kernel modules and firmware itself, through
[Kernel Module Management (KMM)](https://kmm.sigs.k8s.io/), a kubernetes-sigs
project. KMM builds a module image for each node kernel, or pulls an existing
one, then loads the modules and places the firmware on the node.

A `QAICDriver` uses this path when it sets `spec.stack.driver`. A pool without
`spec.stack` uses the driver installed on the host and does not need KMM.

## Requirements

In addition to the [installation requirements](../install.md#before-you-begin):

- [cert-manager](https://cert-manager.io/docs/installation/), installed and
  ready. The KMM webhook needs it.
- KMM v2.8.0 or later, configured with:
  - `worker.runAsUser: 0`. The KMM worker must run as root to set the kernel
    firmware search path while it loads the modules.
  - `worker.firmwareHostPath: /var/lib/firmware`. Do not use the KMM default,
    `/lib/firmware`: KMM removes the firmware it placed there when it unloads
    the modules, which can delete firmware installed by other software.
- A container registry for the per-kernel module images. The cluster must be
  able to pull from it, and also push to it when the images are built in the
  cluster, which is the default.
- For QAIC driver 1.22.0.56 and later, the node kernel must provide the
  `gpu_sched` module. On Ubuntu, it can be in the
  `linux-modules-extra-$(uname -r)` package.

The driver source images (`ghcr.io/quic/cloud_ai_qaic_kmd_src`) and device
plugin images (`ghcr.io/quic/cloud_ai_k8s_device_plugin`) are public.

## Install KMM

### Use the bundled KMM subchart

The `qaic-operator` chart can install a pinned upstream KMM v2.8.0 release,
already configured with the settings above, in the chart release namespace:

```sh
helm upgrade --install qaic-operator \
  qaic/qaic-operator \
  --version <chart-version> \
  --namespace qaic-operator-system --create-namespace \
  --set kernel-module-management.enabled=true
```

The KMM images are upstream images from `gcr.io/k8s-staging-kmm`, pinned by
digest in the chart values.

### Use an existing KMM installation

If KMM is already installed in the cluster, leave
`kernel-module-management.enabled` set to `false`. The existing installation
must meet the version and configuration requirements above.

## Configure the operator for KMM

Tell the operator where KMM runs, so it can check the KMM configuration before
it changes any node. Save the following as `qaic-cluster-config.yaml`, and set
`namespace` to `qaic-operator-system` for the bundled subchart, or to the
namespace of your existing KMM installation:

```yaml
apiVersion: qaic.qualcomm.com/v1alpha1
kind: QAICClusterConfig
metadata:
  name: cluster
spec:
  kmm:
    mode: External
    namespace: qaic-operator-system
    firmware:
      hostPath: /var/lib/firmware
```

```sh
kubectl apply -f qaic-cluster-config.yaml
```

`mode: External` means the operator uses KMM but does not install or upgrade
it. This is also true for the bundled subchart, which Helm manages as part of
the chart release. `kmm.mode: Managed` is not implemented.

## Create a managed driver pool

Create the pull secret for the module image registry in the operand namespace,
which defaults to `qaic-operator-system`:

```sh
kubectl create secret docker-registry qaic-registry \
  --namespace qaic-operator-system \
  --docker-server=<your-registry> \
  --docker-username=<user> \
  --docker-password=<password-or-token>
```

Save the following as `qaic-driver.yaml`. Set the driver version to the
Platform SDK version you want, and list the exact kernel version of each node
(`uname -r`):

```yaml
apiVersion: qaic.qualcomm.com/v1alpha1
kind: QAICDriver
metadata:
  name: qaic
spec:
  nodeSelector:
    qaic.qualcomm.com/device.present: "true"
  stack:
    driver:
      version: "1.21.6.0"
      kernels:
        mode: Explicit
        versions:
        - "6.8.0-124-generic"
      kmodImage:
        repo: <your-registry>/qaic-kmd
        pullSecretName: qaic-registry
      source:
        tag: "0.4.0_1.21.6.0"
```

`source.tag` selects the `ghcr.io/quic/cloud_ai_qaic_kmd_src` image that
matches the driver version. Module images are tagged
`<kernel>-<driver version>` in `kmodImage.repo`. If an image for a kernel is
missing, KMM builds it in the cluster, which takes a few minutes the first
time. `kubectl explain qaicdriver.spec.stack --recursive` lists every field.

```sh
kubectl apply -f qaic-driver.yaml
kubectl get qaicdriver qaic
kubectl get qaicdriver qaic \
  -o jsonpath='{range .status.conditions[*]}{.type}={.status} {.reason}: {.message}{"\n"}{end}'
```

The pool reports `phase: Ready` when every selected node runs the requested
driver version.

## Node checks

The host-setup agent checks each selected node before KMM loads the driver:

- If a `qaic` module from another source is loaded, for example a driver
  installed on the host, the operator does not enroll the node.
- If no `qaic` module is loaded, the node must blacklist the `qaic` module in
  `/etc/modprobe.d`, or the operator does not enroll the node.
- For QAIC driver 1.22.0.56 and later, the agent loads the host `gpu_sched`
  module and writes `/etc/modules-load.d/qaic-gpu_sched.conf`.

The operator labels an excluded node `qaic.qualcomm.com/module-owner=external`,
reports it in the `HostPrereqsReady` condition, and sets `Degraded`.

To move a node from a driver installed on the host to KMM:

1. On the node, blacklist the `qaic`, `qrtr_mhi`, `switchtec`, and `mhi`
   modules in `/etc/modprobe.d`.
2. Unload these modules with `rmmod`. Do not use `modprobe -r`, because it can
   also remove the in-kernel `qrtr` module.
3. Delete the host-setup pod on the node, so the new pod checks the node again:

   ```sh
   kubectl delete pod -n qaic-operator-system \
     -l app.kubernetes.io/component=host-setup \
     --field-selector spec.nodeName=<node>
   ```

4. When the new pod is running, remove the label so the operator checks the
   node again:

   ```sh
   kubectl label node <node> qaic.qualcomm.com/module-owner-
   ```

A managed driver needs host setup. Do not set `hostSetup.enabled: false` for a
pool with a managed driver.

## Driver upgrades

Changing `spec.stack.driver.version` does not change nodes that already run a
driver. Set `spec.rollout.approvedVersion` to the new version to let the
operator upgrade the nodes. Until then, the pool reports `phase: UpgradeHeld`
and the `VersionChangeHeld` condition. Drain QAIC workloads from a node before
it is upgraded.

## Troubleshooting

| Signal | Meaning | Action |
|---|---|---|
| `PrereqsMet=False` `KMMNotInstalled` | The KMM `Module` CRD is not in the cluster | Install KMM |
| `PrereqsMet=False` `FirmwarePathUnsafe` | The KMM firmware path is `/lib/firmware` or unset | Set `worker.firmwareHostPath: /var/lib/firmware` in the KMM configuration and restart the KMM controller |
| `PrereqsMet=False` `FirmwarePathUnverifiable` | The operator cannot read the KMM configuration | Check `spec.kmm.namespace`, or set `spec.kmm.firmware.allowUnverifiedHostPath: true` only after you check the path yourself |
| Event `WorkerRunAsNonRoot` | `worker.runAsUser` is not `0`, so firmware loading fails | Set `worker.runAsUser: 0` in the KMM configuration and restart the KMM controller |
| Event `CertManagerMissing` | cert-manager CRDs are not installed | Install cert-manager |
| `Ready=False` `KMMBuildFailed` | A module image build failed | Check `status.buildFailures` for the reason and kernel versions. The condition can take up to two minutes to appear |
| Build fails with a compiler or module ABI error | The builder does not match the node distribution | Set `spec.stack.driver.build.builder` to `ubuntu-22.04` (gcc-12) or `ubuntu-24.04` (gcc-13) to match the node |
| Load worker reports `Unknown symbol drm_sched_*` | The node did not provide `gpu_sched` (QAIC driver 1.22.0.56 and later) | Install the kernel package that contains `gpu_sched` |
| Load worker `ImagePullBackOff` after a reboot or upgrade | The registry credentials expired | Refresh the pull secret in the operand namespace |

[Documentation home](../README.md)
