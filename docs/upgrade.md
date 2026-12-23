---
title: "Upgrade the QAIC operator"
---
<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# Upgrade the QAIC operator

Upgrade an existing QAIC operator release to chart version 0.3.1. The upgrade
keeps the values you set at installation and the existing `QAICClusterConfig`
and `QAICDriver` resources.

## Before you upgrade

Update the Helm repository and check the installed release:

```sh
helm repo update qaic
helm list --namespace qaic-operator-system
```

## Update the CRDs

Helm installs the CRDs of a chart only on the first install and does not
upgrade them. Apply the QAIC CRDs from the new chart version before you
upgrade the release, so the cluster accepts the new resource fields:

```sh
helm pull qaic/qaic-operator --version 0.3.1 --untar --untardir qaic-operator-chart
kubectl apply --server-side --force-conflicts -f qaic-operator-chart/qaic-operator/crds/
```

`--force-conflicts` lets `kubectl` take ownership of the CRD fields that Helm
created during the first install.

The chart also contains the CRDs of its optional subcharts. Do not use
`helm show crds` for this step, because it prints all of them and would
install the CRDs of subcharts that you did not enable. If you enabled the NFD
subchart, also apply
`qaic-operator-chart/qaic-operator/charts/node-feature-discovery/crds/`.

Check that both QAIC CRDs are still established:

```sh
kubectl get crd qaicclusterconfigs.qaic.qualcomm.com qaicdrivers.qaic.qualcomm.com
```

## Upgrade from 0.2.x

Do these steps before you upgrade a 0.2.x release to 0.3.1.

### Rename the DRA image values

If you set the DRA image values, rename them. Helm ignores the old keys and
does not show an error.

| 0.2.x | 0.3.1 |
|---|---|
| `draRepository` | `dra.repository` |
| `draImage` | `dra.image` |
| `draTag` | `dra.tag` |

### Fix specs that the new validation rejects

The 0.3.1 CRDs validate `QAICDriver` and `QAICClusterConfig` when you apply
them. Objects that are already stored keep working, but the next update to an
object fails until you correct it. Correct these fields:

- Remove `QAICDriver.spec.fallback`. This field is removed.
- Do not set `QAICDriver.spec.nodeSelector` to an empty map.
- Do not set `nfd.mode: Managed`. This value is not implemented.
- Set `image.tag` or `image.digest`. Do not set both.
- Set an image tag or digest for `monitoring.qmonitor.image` when
  `mode: Managed`. Set one for `monitoring.telemetry.image` when
  `enabled: true`.
- Do not run the device plugin and the DRA driver for the same pool. The CRDs
  reject `devicePlugin.mode: Managed` together with a DRA driver.
- Give each item in `deviceClasses` a unique name.

Fields that are accepted but not implemented cause a warning from `kubectl`.
The operator ignores these fields.

### Check the DRA driver configuration

The operator now runs one DRA driver for each `QAICDriver` pool. Check your
configuration for these changes:

- `QAICClusterConfig.spec.exposure.draDriver` is now a default. A
  `QAICDriver` that sets `spec.exposure` owns the full block, including
  `draDriver`.
- `draDriver.deviceClasses` is valid only in `QAICClusterConfig`.
- The operator removes the old cluster-wide DRA DaemonSet from
  `qaic-operator-system`. It starts one DaemonSet, `<driver>-dra`, in the
  operand namespace of each pool.

### Check node enrollment

Only one `QAICDriver` can use `enrollment.mode: Auto`. If more than one pool
uses it, these pools report `Conflicted=True` with reason
`MultipleAutoEnrollers` and do not enroll new nodes.

## Upgrade the release

```sh
helm upgrade --install qaic-operator \
  qaic/qaic-operator \
  --version 0.3.1 \
  --namespace qaic-operator-system --create-namespace \
  --reset-then-reuse-values \
  --wait --timeout 10m
```

`--reset-then-reuse-values` keeps the values that you set during installation,
such as the NFD settings, and takes the defaults of new values from the new
chart. It needs Helm 3.14 or later. Do not use `--reuse-values` to upgrade
from 0.2.x: it keeps the defaults of the old chart, and the upgrade fails with
`nil pointer evaluating interface {}.repository`.

## Check the upgrade

```sh
helm list --namespace qaic-operator-system
kubectl get pods --namespace qaic-operator-system
kubectl get qaicclusterconfig cluster
kubectl get qaicdriver
```

The release reports chart version 0.3.1, the manager pod is `Running`, and the
driver pools return to `phase: Ready`.

## Advanced

If you use [operator-managed driver installation with KMM](advanced/kmm.md),
also do the following.

Before you upgrade the release:

- If you enabled the KMM subchart, also apply its CRDs from
  `qaic-operator-chart/qaic-operator/charts/kmm/crds/`.
- If you manage KMM yourself (`kmm.mode: External`), upgrade it to v2.8.0. See
  [Use an existing KMM installation](advanced/kmm.md#use-an-existing-kmm-installation).
- Correct these fields, which the 0.3.1 validation rejects:
  - Do not set `stack.driver.inTreePolicy: Accept` or `kmm.mode: Managed`.
    These values are not implemented.
  - Do not set `kmm.firmware.hostPath` to `/lib/firmware`.

After the upgrade:

- A managed driver requires host setup. If `hostSetup.enabled` is `false` and
  the driver is managed, the pool reports `Ready=False` with reason
  `HostSetupRequired`.
- The operator does not enroll a node that has a `qaic` module from a
  different source, or a node that does not blacklist that module. The pool
  then reports `Degraded`. See [Node checks](advanced/kmm.md#node-checks).
- The `qaic.qualcomm.com/needs-kmm-enrollment` NFD label is removed. Do not
  use it in selectors.

[Documentation home](README.md)
