---
title: "CEL selectors"
---
<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# CEL selectors

A CEL selector under `exactly` filters devices by the attributes that they
publish in the `qaic.qualcomm.com` domain.

## `cel-sku-ultra.yaml`

Selects SKU `qaic-ultra`. Expected: Running, one SoC.

<!-- manifest: manifests/cel-sku-ultra.yaml -->
```yaml
apiVersion: resource.k8s.io/v1
kind: ResourceClaimTemplate
metadata:
  name: qaic-dra-05-claim
  labels:
    app.kubernetes.io/part-of: qaic-dra-workload-tests
    qaic.qualcomm.com/test-case: "05"
spec:
  metadata:
    labels:
      app.kubernetes.io/part-of: qaic-dra-workload-tests
      qaic.qualcomm.com/test-case: "05"
  spec:
    devices:
      requests:
        - name: qaic
          exactly:
            deviceClassName: qaic.qualcomm.com
            selectors:
              - cel:
                  expression: device.attributes["qaic.qualcomm.com"].sku == "qaic-ultra"
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: qaic-dra-05
  labels:
    app.kubernetes.io/part-of: qaic-dra-workload-tests
    qaic.qualcomm.com/test-case: "05"
spec:
  replicas: 1
  selector:
    matchLabels:
      app.kubernetes.io/part-of: qaic-dra-workload-tests
      qaic.qualcomm.com/test-case: "05"
  template:
    metadata:
      labels:
        app.kubernetes.io/part-of: qaic-dra-workload-tests
        qaic.qualcomm.com/test-case: "05"
    spec:
      resourceClaims:
        - name: qaic
          resourceClaimTemplateName: qaic-dra-05-claim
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
