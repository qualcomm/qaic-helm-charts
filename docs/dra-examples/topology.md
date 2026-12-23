---
title: "Topology"
---
<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# Topology

Claim constraints group or spread SoCs by topology attributes. There is no
switch device type: switch locality comes from the constraint.

## `match-pci-switch-l1.yaml`

Two SoCs that share one `pci_switch_l1` value. Expected: Running, two SoCs
behind one switch.

<!-- manifest: manifests/match-pci-switch-l1.yaml -->
```yaml
apiVersion: resource.k8s.io/v1
kind: ResourceClaimTemplate
metadata:
  name: qaic-dra-06-claim
  labels:
    app.kubernetes.io/part-of: qaic-dra-workload-tests
    qaic.qualcomm.com/test-case: "06"
spec:
  metadata:
    labels:
      app.kubernetes.io/part-of: qaic-dra-workload-tests
      qaic.qualcomm.com/test-case: "06"
  spec:
    devices:
      requests:
        - name: qaic
          exactly:
            deviceClassName: qaic.qualcomm.com
            allocationMode: ExactCount
            count: 2
      constraints:
        - matchAttribute: qaic.qualcomm.com/pci_switch_l1
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: qaic-dra-06
  labels:
    app.kubernetes.io/part-of: qaic-dra-workload-tests
    qaic.qualcomm.com/test-case: "06"
spec:
  replicas: 1
  selector:
    matchLabels:
      app.kubernetes.io/part-of: qaic-dra-workload-tests
      qaic.qualcomm.com/test-case: "06"
  template:
    metadata:
      labels:
        app.kubernetes.io/part-of: qaic-dra-workload-tests
        qaic.qualcomm.com/test-case: "06"
    spec:
      resourceClaims:
        - name: qaic
          resourceClaimTemplateName: qaic-dra-06-claim
      containers:
        - name: workload
          image: docker.io/library/busybox:1.37
          command:
            - sh
            - -c
            - |
              ls /dev/accel || true
              sleep 3600
          resources:
            claims:
              - name: qaic
```

## `distinct-board-serial.yaml`

Four SoCs, each with a different `board_serial`. Expected: Running, one SoC on
each board.

<!-- manifest: manifests/distinct-board-serial.yaml -->
```yaml
apiVersion: resource.k8s.io/v1
kind: ResourceClaimTemplate
metadata:
  name: qaic-dra-07-claim
  labels:
    app.kubernetes.io/part-of: qaic-dra-workload-tests
    qaic.qualcomm.com/test-case: "07"
spec:
  metadata:
    labels:
      app.kubernetes.io/part-of: qaic-dra-workload-tests
      qaic.qualcomm.com/test-case: "07"
  spec:
    devices:
      requests:
        - name: qaic
          exactly:
            deviceClassName: qaic.qualcomm.com
            allocationMode: ExactCount
            count: 4
      constraints:
        - distinctAttribute: qaic.qualcomm.com/board_serial
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: qaic-dra-07
  labels:
    app.kubernetes.io/part-of: qaic-dra-workload-tests
    qaic.qualcomm.com/test-case: "07"
spec:
  replicas: 1
  selector:
    matchLabels:
      app.kubernetes.io/part-of: qaic-dra-workload-tests
      qaic.qualcomm.com/test-case: "07"
  template:
    metadata:
      labels:
        app.kubernetes.io/part-of: qaic-dra-workload-tests
        qaic.qualcomm.com/test-case: "07"
    spec:
      resourceClaims:
        - name: qaic
          resourceClaimTemplateName: qaic-dra-07-claim
      containers:
        - name: workload
          image: docker.io/library/busybox:1.37
          command:
            - sh
            - -c
            - |
              ls /dev/accel || true
              sleep 3600
          resources:
            claims:
              - name: qaic
```

[DRA examples](README.md) · [Documentation home](../README.md)
