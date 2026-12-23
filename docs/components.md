---
title: "QAIC components"
---
<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# QAIC components

These components make up the QAIC Kubernetes integration. The
[installation](install.md) sets up the QAIC operator, which runs host setup and
the DRA driver on the selected nodes.

## QAIC operator

Applies the `QAICClusterConfig` and `QAICDriver` resources, prepares the
selected nodes, and reports the status of the configuration and of each driver
pool. The `qaic-operator` chart installs it.

## Host setup

Runs on each selected node. The operator starts it for each pool. It loads the
kernel modules that the QAIC driver needs. After the QAIC driver loads, it
disables PCIe Access Control Services (ACS) and writes the CDI specification of
the node.

## DRA driver

Publishes QAIC devices through Kubernetes Dynamic Resource Allocation (DRA),
allocates claims, and creates the CDI data that the container runtime uses.
The operator runs one DRA driver for each `QAICDriver` pool. See
[Expose devices with DRA](dra-driver.md).

## Device plugin

Exposes QAIC devices through the Kubernetes device plugin API, for pools that
use that exposure mode instead of DRA.

## Node Feature Discovery (NFD)

Finds the nodes that have QAIC accelerators and labels them, so that a pool can
select them. The chart can install NFD as a subchart, or you can use an
existing NFD installation. See [Node Feature Discovery](advanced/nfd.md).

## AICM exporter

Exports QAIC accelerator metrics for monitoring systems. See
[AICM metrics](advanced/metrics/aicm.md).

## CDI generator

Creates or checks Container Device Interface (CDI) specifications that make a
QAIC device available inside a container. The DRA driver writes the CDI data
for its claims, so a DRA workload does not need the standalone generator. See
[QAIC CDI generator](advanced/cdi-generator.md).

## Advanced

[Kernel Module Management (KMM)](advanced/kmm.md) lets the operator install
the QAIC kernel modules and firmware on the selected nodes, instead of using a
driver installed on the host. KMM needs cert-manager for its webhook. The chart
can install KMM as a subchart, but it does not install cert-manager.

[Documentation home](README.md)
