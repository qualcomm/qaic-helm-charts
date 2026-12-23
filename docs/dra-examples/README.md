---
title: "DRA examples"
permalink: /docs/dra-examples/
---
<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# DRA examples

Workload manifests for the QAIC DRA driver on Kubernetes 1.36 or later. The
manifests do not set a namespace and use the public
`docker.io/library/busybox:1.37` image.

Each workload lists `/dev/accel` and then sleeps. That listing is the check: a
container sees exactly the `/dev/accel/accelN` nodes of the devices allocated
to its claim, and nothing else. Containers receive the device nodes and the
device group. To find the allocated devices, read the claim or `/dev/accel`.

The expected results assume one node with four Cloud AI 80 PCIe Ultra 080
cards: 16 SoCs, four for each board serial and each `pci_switch_l1`. Device
names differ on other hardware.

- [Extended resources](extended-resources.md)
- [Native claims](native-claims.md)
- [CEL selectors](cel-selectors.md)
- [Topology](topology.md)

## Prepare a namespace

```sh
NS="${NS:-qaic-dra-test}"
kubectl create namespace "$NS"
```

## Run an example

Each page shows its manifests, which are also in the
[`manifests`](https://github.com/qualcomm/qaic-helm-charts/tree/main/docs/dra-examples/manifests)
directory. Apply a manifest and check its allocation, then delete it:

```sh
BASE=https://raw.githubusercontent.com/qualcomm/qaic-helm-charts/main/docs/dra-examples/manifests
kubectl apply -n "$NS" -f "$BASE/extended-one.yaml"
kubectl get deployments,pods -n "$NS" \
  -l app.kubernetes.io/part-of=qaic-dra-workload-tests -o wide
kubectl delete -n "$NS" -f "$BASE/extended-one.yaml" --ignore-not-found --wait
```

| File | Request | Expected result |
|---|---|---|
| [`extended-one.yaml`](extended-resources.md#extended-oneyaml) | Extended `qualcomm.com/qaic`, count 1 | Running, one SoC |
| [`extended-two.yaml`](extended-resources.md#extended-twoyaml) | Extended `qualcomm.com/qaic`, count 2 | Running, two SoCs |
| [`native-one-soc.yaml`](native-claims.md#native-one-socyaml) | Native, one SoC | Running, one SoC |
| [`native-card.yaml`](native-claims.md#native-cardyaml) | One card through `qaic-ultra.qualcomm.com` | Running, all four SoCs of one card |
| [`first-available.yaml`](native-claims.md#first-availableyaml) | AI 100 Ultra card first, then one SoC | Running through `qaic/one-soc-fallback` |
| [`cel-sku-ultra.yaml`](cel-selectors.md#cel-sku-ultrayaml) | Native CEL selector for SKU `qaic-ultra` | Running, one SoC |
| [`match-pci-switch-l1.yaml`](topology.md#match-pci-switch-l1yaml) | Two SoCs that share `pci_switch_l1` | Running, two SoCs behind one switch |
| [`distinct-board-serial.yaml`](topology.md#distinct-board-serialyaml) | Four SoCs with distinct `board_serial` | Running, one SoC on each board |

## Inspect a running example

The allocation of the claim and the view of the container must name the same
devices:

```sh
kubectl get resourceclaims -n "$NS" -o json | jq -r '.items[]
  | "\(.metadata.name): \([.status.allocation.devices.results[]? | "\(.request)->\(.device)"] | join(","))"'
kubectl logs -n "$NS" deploy/qaic-dra-03
```

## Clean up

```sh
kubectl delete namespace "$NS"
```

[Documentation home](../README.md)
