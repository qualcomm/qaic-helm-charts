---
title: "DRA feature matrix"
---
<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# DRA feature matrix

This matrix describes the behavior of the QAIC DRA driver in chart version
0.3.1. Native DRA needs Kubernetes 1.34 or later. DRA extended resources need
Kubernetes 1.36 or later.

| Feature | Status | Behavior |
|---|---|---|
| Native claims and ResourceClaimTemplates | Supported, Kubernetes 1.34+ | Preferred path for selectors, topology, tolerations, and alternatives. |
| ResourceSlices and DeviceClasses | Supported | ResourceSlices publish SoCs, cards grouped by board, attributes, and shared counters. Six default classes are provided. |
| Extended resources | Supported, Kubernetes 1.36+ | Short syntax such as `qualcomm.com/qaic: 1`. It has no native claim policy. |
| Claim splitting | Optional, Kubernetes 1.36+ | Splits `qualcomm.com/qaic` requests for more than 32 devices into several claims. Enable it with `splitClaims.enabled`. |
| SoC requests | Supported | `qaic.qualcomm.com` or `qualcomm.com/qaic` selects one accelerator SoC. |
| Card requests | Supported | Card membership comes from the firmware board serial. The width is the discovered board width. |
| Ultra and Ultra Plus | Supported | Card classes selected by SKU, not topology aliases or switch groups. |
| AI 80 Ultra, AI 100 Ultra, and AI 200 | Supported | Card classes selected by model. |
| Topology placement | Supported, native claims | Use attributes such as `pci_switch_lN`, PCIe root, NUMA node, or board serial with claim constraints. |
| Prioritized alternatives | Supported, native claims | `firstAvailable` is available to native requests, not to extended resources. |
| Shared claims | Supported | Several pods can reference one allocated `ResourceClaim`. |
| Device taints and health | Supported, Kubernetes 1.36+ | Configured and health taints apply to devices and to the cards that contain them. A taint can apply to all nodes or to one node. At most 16 taints apply to one device. Diagnostic workloads need native tolerations. |
| CDI | Supported | Allocated claims receive CDI data for the claim, device nodes where available, and group IDs. |
| Simulation | Supported | Synthetic devices test scheduling, allocation, topology, counters, and CDI injection. |
| Switch devices | Not supported | Switch locality is an attribute constraint. There is no switch device type or switch DeviceClass. |
| Fractional sharing | Not supported | DRA does not provide the fractional sharing of the device plugin. |
| Custom CEL through the CRD | Not supported | The selectors that the CRD generates combine the supported type, model, and SKU fields only. |
| DeviceTaintRule deployment | Not supported | The driver uses configured and health taints. It does not deploy cluster-wide `DeviceTaintRule` objects. |

## Default device classes

| DeviceClass | Extended resource | Devices |
|---|---|---|
| `qaic.qualcomm.com` | `qualcomm.com/qaic` | One SoC |
| `qaic-ultra.qualcomm.com` | `qualcomm.com/qaic-ultra` | One PCIe Ultra or PCIe Ultra 080 card |
| `qaic-ultra-plus.qualcomm.com` | `qualcomm.com/qaic-ultra-plus` | One PCIe Ultra Plus card |
| `qaic-ai80-ultra.qualcomm.com` | `qualcomm.com/qaic-ai80-ultra` | One Cloud AI 80 PCIe Ultra 080 card |
| `qaic-ai100-ultra.qualcomm.com` | `qualcomm.com/qaic-ai100-ultra` | One Cloud AI 100 PCIe Ultra card |
| `qaic-ai200.qualcomm.com` | `qualcomm.com/qaic-ai200` | One Cloud AI 200 card |

[Documentation home](README.md)
