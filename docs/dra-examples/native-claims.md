---
title: "Native claims"
---
<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# Native claims

A `ResourceClaimTemplate` names a DeviceClass, and the pod template of the
Deployment references it through `spec.resourceClaims`.

## `native-one-soc.yaml`

One SoC from `qaic.qualcomm.com`. Expected: Running, one SoC.

<!-- manifest: manifests/native-one-soc.yaml -->
```yaml
apiVersion: resource.k8s.io/v1
kind: ResourceClaimTemplate
metadata:
  name: qaic-dra-03-claim
  labels:
    app.kubernetes.io/part-of: qaic-dra-workload-tests
    qaic.qualcomm.com/test-case: "03"
spec:
  metadata:
    labels:
      app.kubernetes.io/part-of: qaic-dra-workload-tests
      qaic.qualcomm.com/test-case: "03"
  spec:
    devices:
      requests:
        - name: qaic
          exactly:
            deviceClassName: qaic.qualcomm.com
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: qaic-dra-03
  labels:
    app.kubernetes.io/part-of: qaic-dra-workload-tests
    qaic.qualcomm.com/test-case: "03"
spec:
  replicas: 1
  selector:
    matchLabels:
      app.kubernetes.io/part-of: qaic-dra-workload-tests
      qaic.qualcomm.com/test-case: "03"
  template:
    metadata:
      labels:
        app.kubernetes.io/part-of: qaic-dra-workload-tests
        qaic.qualcomm.com/test-case: "03"
    spec:
      resourceClaims:
        - name: qaic
          resourceClaimTemplateName: qaic-dra-03-claim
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

## `native-card.yaml`

One whole card through `qaic-ultra.qualcomm.com`. Expected: Running, all four
SoCs of one card. The allocation names the card, for example `card0`. The
`socCount` attribute of the card device reports the number of SoCs.

<!-- manifest: manifests/native-card.yaml -->
```yaml
apiVersion: resource.k8s.io/v1
kind: ResourceClaimTemplate
metadata:
  name: qaic-dra-08-claim
  labels:
    app.kubernetes.io/part-of: qaic-dra-workload-tests
    qaic.qualcomm.com/test-case: "08"
spec:
  metadata:
    labels:
      app.kubernetes.io/part-of: qaic-dra-workload-tests
      qaic.qualcomm.com/test-case: "08"
  spec:
    devices:
      requests:
        - name: qaic
          exactly:
            deviceClassName: qaic-ultra.qualcomm.com
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: qaic-dra-08
  labels:
    app.kubernetes.io/part-of: qaic-dra-workload-tests
    qaic.qualcomm.com/test-case: "08"
spec:
  replicas: 1
  selector:
    matchLabels:
      app.kubernetes.io/part-of: qaic-dra-workload-tests
      qaic.qualcomm.com/test-case: "08"
  template:
    metadata:
      labels:
        app.kubernetes.io/part-of: qaic-dra-workload-tests
        qaic.qualcomm.com/test-case: "08"
    spec:
      resourceClaims:
        - name: qaic
          resourceClaimTemplateName: qaic-dra-08-claim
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

## `first-available.yaml`

`firstAvailable` tries an AI 100 Ultra card first, then falls back to one SoC.
Expected on the reference node, which has no AI 100 Ultra cards: Running
through `qaic/one-soc-fallback`.

<!-- manifest: manifests/first-available.yaml -->
```yaml
apiVersion: resource.k8s.io/v1
kind: ResourceClaimTemplate
metadata:
  name: qaic-dra-09-claim
  labels:
    app.kubernetes.io/part-of: qaic-dra-workload-tests
    qaic.qualcomm.com/test-case: "09"
spec:
  metadata:
    labels:
      app.kubernetes.io/part-of: qaic-dra-workload-tests
      qaic.qualcomm.com/test-case: "09"
  spec:
    devices:
      requests:
        - name: qaic
          firstAvailable:
            - name: ai100-ultra-card
              deviceClassName: qaic-ai100-ultra.qualcomm.com
            - name: one-soc-fallback
              deviceClassName: qaic.qualcomm.com
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: qaic-dra-09
  labels:
    app.kubernetes.io/part-of: qaic-dra-workload-tests
    qaic.qualcomm.com/test-case: "09"
spec:
  replicas: 1
  selector:
    matchLabels:
      app.kubernetes.io/part-of: qaic-dra-workload-tests
      qaic.qualcomm.com/test-case: "09"
  template:
    metadata:
      labels:
        app.kubernetes.io/part-of: qaic-dra-workload-tests
        qaic.qualcomm.com/test-case: "09"
    spec:
      resourceClaims:
        - name: qaic
          resourceClaimTemplateName: qaic-dra-09-claim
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
