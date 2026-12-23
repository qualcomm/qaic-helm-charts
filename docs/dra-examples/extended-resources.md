---
title: "Extended resources"
---
<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# Extended resources

A pod requests QAIC SoCs through the `qualcomm.com/qaic` extended resource,
with matching requests and limits. Kubernetes 1.36 creates the DRA claim for
the pod, so the manifest has no claim object.

## `extended-one.yaml`

One SoC. Expected: Running, one SoC in `/dev/accel`.

<!-- manifest: manifests/extended-one.yaml -->
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: qaic-dra-01
  labels:
    app.kubernetes.io/part-of: qaic-dra-workload-tests
    qaic.qualcomm.com/test-case: "01"
spec:
  replicas: 1
  selector:
    matchLabels:
      app.kubernetes.io/part-of: qaic-dra-workload-tests
      qaic.qualcomm.com/test-case: "01"
  template:
    metadata:
      labels:
        app.kubernetes.io/part-of: qaic-dra-workload-tests
        qaic.qualcomm.com/test-case: "01"
    spec:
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
            requests:
              qualcomm.com/qaic: 1
            limits:
              qualcomm.com/qaic: 1
```

## `extended-two.yaml`

Two SoCs. Expected: Running, two SoCs in `/dev/accel`.

<!-- manifest: manifests/extended-two.yaml -->
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: qaic-dra-02
  labels:
    app.kubernetes.io/part-of: qaic-dra-workload-tests
    qaic.qualcomm.com/test-case: "02"
spec:
  replicas: 1
  selector:
    matchLabels:
      app.kubernetes.io/part-of: qaic-dra-workload-tests
      qaic.qualcomm.com/test-case: "02"
  template:
    metadata:
      labels:
        app.kubernetes.io/part-of: qaic-dra-workload-tests
        qaic.qualcomm.com/test-case: "02"
    spec:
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
            requests:
              qualcomm.com/qaic: 2
            limits:
              qualcomm.com/qaic: 2
```

[DRA examples](README.md) · [Documentation home](../README.md)
