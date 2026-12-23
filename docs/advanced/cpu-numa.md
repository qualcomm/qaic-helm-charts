---
title: "NUMA-local CPUs"
---
<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# NUMA-local CPUs

The QAIC DRA driver and the
[Kubernetes CPU DRA driver](https://github.com/kubernetes-sigs/dra-driver-cpu)
both publish the `resource.kubernetes.io/numaNode` attribute. A claim that
requests a QAIC device and CPUs can constrain both requests to the same value
of that attribute. The scheduler then allocates exclusive CPUs from the NUMA
node of the accelerator.

## Requirements

- Kubernetes 1.34 or later.
- containerd 2.0 or later, or CRI-O 1.30 or later. Both enable NRI and CDI by
  default.
- The kubelet CPU manager policy is `none`, the default. The CPU DRA driver
  does not work with the kubelet CPU manager.
- The QAIC operator and DRA driver are installed. See the
  [installation](../install.md).

## Install the CPU DRA driver

```sh
helm install dra-driver-cpu oci://registry.k8s.io/dra-driver-cpu/charts/dra-driver-cpu \
  --version 0.3.1 --namespace kube-system \
  --set-json 'nodeSelector={"qaic.qualcomm.com/device.present":"true"}'
```

The driver publishes one device for each NUMA node, named `cpudevnuma000`,
`cpudevnuma001`, and so on. Each device has a `dra.cpu/cpu` capacity equal to
its number of CPUs.

## Check the NUMA attribute

```sh
kubectl get resourceslices -o json | jq -r '.items[].spec.devices[]?
  | "\(.name)\t\(.attributes["resource.kubernetes.io/numaNode"].int // "-")"'
```

Every QAIC device and `cpudevnuma*` device that you plan to use must show a
number. A device without a NUMA node cannot satisfy the constraint.

## Request a card and local CPUs

```yaml
apiVersion: resource.k8s.io/v1
kind: ResourceClaimTemplate
metadata:
  name: card-with-local-cpus
spec:
  spec:
    devices:
      requests:
        - name: qaic
          exactly:
            deviceClassName: qaic-ultra.qualcomm.com
        - name: cpus
          exactly:
            deviceClassName: dra.cpu
            capacity:
              requests:
                dra.cpu/cpu: "16"
      constraints:
        - requests: ["qaic", "cpus"]
          matchAttribute: resource.kubernetes.io/numaNode
---
apiVersion: v1
kind: Pod
metadata:
  name: numa-aligned
spec:
  resourceClaims:
    - name: devices
      resourceClaimTemplateName: card-with-local-cpus
  containers:
    - name: app
      image: docker.io/library/busybox:1.37
      command: [sh, -c, 'grep Cpus_allowed_list /proc/self/status; sleep infinity']
      resources:
        requests: {cpu: "16", memory: 1Gi}
        limits: {cpu: "16", memory: 1Gi}
        claims:
          - name: devices
```

Replace `qaic-ultra.qualcomm.com` with the DeviceClass for your hardware. Set
the container `cpu` requests and limits equal to `dra.cpu/cpu`. Before
Kubernetes 1.37, the scheduler and kubelet do not count CPUs allocated through
claims. See the
[workload requirements](https://github.com/kubernetes-sigs/dra-driver-cpu/blob/main/docs/user/workload-requirements.md)
of the CPU driver.

## Check the allocation

```sh
kubectl get resourceclaims -o jsonpath='{range .items[*]}{.status.allocation.devices.results[*].device}{"\n"}{end}'
kubectl logs numa-aligned
```

On the node, read the CPUs of the allocated NUMA node, for example node 0:

```sh
cat /sys/devices/system/node/node0/cpulist
```

The claim lists QAIC devices and a `cpudevnumaNNN` device on the same NUMA
node. The `Cpus_allowed_list` of the pod falls within the `cpulist` of that
node.

## Notes

- The CPU driver pins CPUs only. Memory is allocated on the NUMA node where it
  is first used, which is usually the node of the pinned CPUs.
- A card publishes `numaNode` only when all of its SoCs report the same node.
- Keep every CPU online. With v0.3.1 of the CPU driver, an offline CPU can
  cause it to assign CPUs from the wrong NUMA node.
- On one AI 80 Ultra card running TinyLlama with TP=4 and 16 CPUs, NUMA-local
  CPUs gave 15–26% more throughput than a pod without a CPU claim, at 4–16
  concurrent requests.

[Documentation home](../README.md)
