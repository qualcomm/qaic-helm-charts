---
title: "Chart values"
---
<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# Chart values

The default values of the `qaic-operator` chart, with a comment for each
setting, are in
[`charts/qaic-operator/values.yaml`](https://github.com/qualcomm/qaic-helm-charts/blob/main/charts/qaic-operator/values.yaml).
To print the values of a published chart version:

```sh
helm show values qaic/qaic-operator --version 0.3.1
```

Review them before you override image, scheduling, resource, monitoring, or
NFD settings.

## Operand images

The `dra`, `hostSetup`, and `cdiGenerator` values set the default images of
the operands that the operator runs. Each block has `repository`, `image`, and
`tag`. The chart writes these defaults to the `<release>-images-config`
ConfigMap. An image that you set in a `QAICDriver` or `QAICClusterConfig`
overrides the default. When a Helm upgrade changes these values, the operator
restarts the operands that do not pin their image.

Chart version 0.3.1 renames the DRA image values. Helm ignores the old keys
and does not show an error. See
[Rename the DRA image values](upgrade.md#rename-the-dra-image-values).

## Claim splitting

The `splitClaims` values enable claim splitting for pods that request more
than 32 devices. See
[Requests for more than 32 devices](dra-driver.md#requests-for-more-than-32-devices).

## Operator metrics

The `monitoring.operator` values expose the metrics of the operator controller
and can create a `ServiceMonitor` for them. See
[Operator metrics](advanced/metrics/operator.md). They do not configure the
AICM device metrics, which you set in the `QAICClusterConfig`. See
[AICM metrics](advanced/metrics/aicm.md).

## Node Feature Discovery

The `node-feature-discovery` values configure the optional NFD subchart. See
[Node Feature Discovery](advanced/nfd.md).

## Advanced

The `kernel-module-management` values configure the optional KMM subchart. See
[Operator-managed driver installation with KMM](advanced/kmm.md).

[Documentation home](README.md)
