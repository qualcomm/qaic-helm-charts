---
title: "Native DRA claims and workloads"
---
<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# Native DRA claims and workloads

Use a native claim when the workload needs device classes, topology
constraints, or device attributes. Native ResourceClaim APIs need Kubernetes
1.34 or later.

## Inspect the QAIC device classes

Inspect the device classes before you create a claim:

```sh
kubectl get deviceclass
kubectl get deviceclass qaic.qualcomm.com -o yaml
```

The `qaic.qualcomm.com` class selects one SoC. The
[DRA feature matrix](../dra-features.md#default-device-classes) lists the card
classes.

## Create a ResourceClaimTemplate

Save this template, which requests one SoC from the `qaic.qualcomm.com`
device class, as `qaic-claim-template.yaml`:

```yaml
apiVersion: resource.k8s.io/v1
kind: ResourceClaimTemplate
metadata:
  name: single-qaic
spec:
  spec:
    devices:
      requests:
      - name: qaic
        exactly:
          deviceClassName: qaic.qualcomm.com
```

Apply the template, then create a workload that references it, as in the
example below:

```sh
kubectl apply -f qaic-claim-template.yaml
kubectl get resourceclaimtemplate single-qaic
```

## Select by topology attributes

For a request that depends on topology, add a CEL selector under `exactly`.
The driver publishes attributes such as `resource.kubernetes.io/numaNode` when
it is known, `resource.kubernetes.io/pcieRoot`, and `pci_switch_lN` and
`board_serial` in the `qaic.qualcomm.com` domain. These are attributes, not
switch devices. For example:

```yaml
selectors:
- cel:
    expression: device.attributes["resource.kubernetes.io"].numaNode == 0
```

## Native DRA workload

This example is
[`native-one-soc.yaml`](../dra-examples/native-claims.md#native-one-socyaml).
Native DRA connects a `ResourceClaimTemplate` to a Deployment through
`spec.resourceClaims` in the pod template. The request name is `qaic` in both
objects. The [native claims](../dra-examples/native-claims.md) page also has
card and `firstAvailable` variants.

<!-- manifest: ../dra-examples/manifests/native-one-soc.yaml -->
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

Save it as `qaic-native-dra.yaml`, then apply it and check the claim
allocation and the Deployment:

```sh
kubectl apply -f qaic-native-dra.yaml
kubectl get resourceclaim -w
kubectl get deployment qaic-dra-03 -w
kubectl describe resourceclaim
kubectl get pods -l app.kubernetes.io/part-of=qaic-dra-workload-tests
kubectl logs deploy/qaic-dra-03
```

The generated claim is allocated, the pod of the Deployment is `Running`, and
the allocated devices are listed under `/dev/accel` in its log.

[Documentation home](../README.md)
