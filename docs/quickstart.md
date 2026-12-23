---
title: "Quickstart"
---
<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# Quickstart

Run a pod that requests one QAIC accelerator, and check that the pod can use
it.

## Before you begin

- Complete the [installation](install.md). The driver pool must report
  `HostSetupReady=True` and `ExposureReady=True`, and each QAIC node must
  publish a `ResourceSlice`.
- Kubernetes 1.36 or later. The pod requests the accelerator as a DRA
  extended resource.

## Run a workload

Save the following as `qaic-pod.yaml`, and use the image tag that matches the
Platform SDK version on your nodes:

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: qaic-pod
spec:
  restartPolicy: Never
  containers:
  - name: qaic
    image: ghcr.io/quic/cloud_ai_inference_ubuntu24:1.22.8.1
    command: ["sleep", "3600"]
    resources:
      limits:
        qualcomm.com/qaic: 1
```

Apply the pod and check the allocation:

```sh
kubectl apply -f qaic-pod.yaml
kubectl get pod qaic-pod -w
kubectl get resourceclaims
kubectl exec qaic-pod -- /opt/qti-aic/tools/qaic-util -q
```

The pod starts on a QAIC node, and a `ResourceClaim` shows the allocated
accelerator. The pod can use the accelerator when `qaic-util` lists a device
with `Status:Ready`.

If the pod stays `Pending`, check its events:

```sh
kubectl describe pod qaic-pod
kubectl get events --field-selector involvedObject.name=qaic-pod
```

## Clean up

```sh
kubectl delete -f qaic-pod.yaml
```

## Next steps

- [QAIC resource model](resource-model.md) explains the QAIC resources and the
  DRA flow.
- [Expose devices with DRA](dra-driver.md) covers device publication and
  allocation.
- [DRA examples](dra-examples/README.md) has more workload manifests, including
  native claims and topology constraints.

[Documentation home](README.md)
