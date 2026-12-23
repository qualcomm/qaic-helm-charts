<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# qaic-helm-charts

Helm charts for running Qualcomm® Cloud AI accelerators (QAIC) on Kubernetes.

| Chart | Description |
|---|---|
| [`qaic-operator`](charts/qaic-operator/README.md) | The QAIC operator. It prepares QAIC nodes and makes their accelerators available to workloads through Dynamic Resource Allocation (DRA) or a device plugin |

The [QAIC Kubernetes documentation](https://qualcomm.github.io/qaic-helm-charts/docs/)
covers installation, upgrades, DRA, troubleshooting, and advanced integrations.

## Branches

**main**: Primary development branch. Contributors should develop submissions based on this branch, and submit pull requests to this branch.

## Requirements

- Kubernetes 1.33 or later, with containerd 2.0 or later, and cluster-admin
  access. The quickstart below requests accelerators as DRA extended resources,
  which needs Kubernetes 1.36 or later.
- Linux `amd64` nodes with Qualcomm Cloud AI accelerators and the QAIC driver
  installed from the Cloud AI Platform SDK. See the
  [Cloud AI SDK installation guide](https://qualcomm.github.io/cloud-ai-sdk-pages/latest/Getting-Started/Installation/).
- Helm 3 or later.

## Installation Instructions

Charts are published to a Helm repository hosted on GitHub Pages. Add the
repository, then install the chart with its bundled Node Feature Discovery
(NFD), which finds the nodes that have QAIC accelerators:

```sh
helm repo add qaic https://qualcomm.github.io/qaic-helm-charts
helm repo update
helm install qaic-operator \
  qaic/qaic-operator \
  --version 0.3.1 \
  --namespace qaic-operator-system --create-namespace \
  --set node-feature-discovery.enabled=true
```

If the cluster already runs NFD, leave out
`--set node-feature-discovery.enabled=true` and configure the existing NFD as
described in the [chart README](charts/qaic-operator/README.md#option-1-bring-your-own-nfd).

Check that the operator is running and that both QAIC CRDs are installed:

```sh
kubectl get pods --namespace qaic-operator-system
kubectl get crd qaicclusterconfigs.qaic.qualcomm.com qaicdrivers.qaic.qualcomm.com
```

## Quickstart

This path uses the QAIC driver that is already installed on your nodes. The
operator prepares those nodes, runs the DRA driver on them, and the scheduler
allocates accelerators to pods that request them. The chart does not create
any QAIC resources, so you create them in the steps below.

1. Set the cluster-wide policy. Save the following as
   `qaic-cluster-config.yaml`:

   ```yaml
   apiVersion: qaic.qualcomm.com/v1alpha1
   kind: QAICClusterConfig
   metadata:
     name: cluster
   spec:
     enrollment:
       mode: Auto
     exposure:
       mode: DRA
       draDriver:
         mode: Managed
   ```

   The resource must be named `cluster`. Fields you leave out keep their
   defaults. With `enrollment.mode: Auto`, the operator gives NFD a rule that
   labels each node with a QAIC accelerator
   `qaic.qualcomm.com/device.present=true`.

2. Create a driver pool for the nodes that NFD labels. Save the following as
   `qaic-driver.yaml`:

   ```yaml
   apiVersion: qaic.qualcomm.com/v1alpha1
   kind: QAICDriver
   metadata:
     name: qaic
   spec:
     nodeSelector:
       qaic.qualcomm.com/device.present: "true"
   ```

   If NFD later stops reporting the accelerator on a node, NFD removes the
   label, and the node leaves the pool until the label returns.

3. Apply both resources and check the pool:

   ```sh
   kubectl apply -f qaic-cluster-config.yaml -f qaic-driver.yaml
   kubectl get nodes -l qaic.qualcomm.com/device.present=true
   kubectl get qaicdriver qaic
   kubectl get qaicdriver qaic \
     -o jsonpath='{range .status.conditions[*]}{.type}={.status} {.reason}: {.message}{"\n"}{end}'
   kubectl get resourceslices
   ```

   NFD usually labels the QAIC nodes within a minute. The pool is ready for
   workloads when `HostSetupReady` and `ExposureReady` are `True` and each QAIC
   node publishes a `ResourceSlice`. The `Discovery` condition reports how many
   nodes NFD found.

4. Run a pod that requests one accelerator. Save the following as
   `qaic-pod.yaml`, and use the image tag that matches the Platform SDK
   version on your nodes:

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

   ```sh
   kubectl apply -f qaic-pod.yaml
   kubectl get pod qaic-pod -w
   kubectl get resourceclaims
   kubectl exec qaic-pod -- /opt/qti-aic/tools/qaic-util -q
   ```

   The pod starts on a QAIC node, and a `ResourceClaim` shows the allocated
   accelerator. The pod can use the accelerator when `qaic-util` lists a
   device with `Status:Ready`.

5. Clean up:

   ```sh
   kubectl delete -f qaic-pod.yaml
   kubectl delete -f qaic-driver.yaml -f qaic-cluster-config.yaml
   helm uninstall qaic-operator --namespace qaic-operator-system
   ```

To run without NFD, install the chart without
`--set node-feature-discovery.enabled=true`, leave out the `enrollment` block
in step 1, and label each QAIC node yourself:

```sh
kubectl label node <node> qaic.qualcomm.com/device.present=true
```

The [`qaic-operator` chart README](charts/qaic-operator/README.md) covers the
chart options, automatic node discovery, claim splitting, monitoring, and
advanced integrations.

## Usage

List the chart values and CRDs:

```sh
helm show values qaic/qaic-operator --version 0.3.1
helm show crds qaic/qaic-operator --version 0.3.1
```

See each chart's README for its options.

### Versioning

A chart's `version` and `appVersion` match the release of the component it
deploys: `qaic-operator` 0.3.1 deploys operator 0.3.1.

## Development

```
charts/<chart>/   one directory per chart
docs/             documentation published to GitHub Pages
hack/             helper scripts used by the Makefile and workflows
Makefile          dependencies, lint, docs check, package
```

```sh
make lint                            # fetch dependencies, lint, and render
make docs-check                      # check the docs/ pages and links
make package                         # write dist/<chart>-<version>.tgz
```

To release a chart, bump `version` in its `Chart.yaml` and merge the change to
`main`. The release workflow publishes each new chart version as a GitHub
Release and adds it to the Helm repository index on the `gh-pages` branch.
Chart changes merged without a version bump are not published. Changes to
`docs/` are published to the same `gh-pages` branch, under `docs/`.

See [CONTRIBUTING.md](CONTRIBUTING.md) for the contribution process and for
how chart content is kept in sync with the component sources.

## Related projects

- [Cloud AI SDK documentation](https://qualcomm.github.io/cloud-ai-sdk-pages/latest/)
- [cloud-ai-sdk](https://github.com/qualcomm/cloud-ai-sdk): examples and
  tutorials for Cloud AI accelerators
- [cloud-ai-containers](https://github.com/qualcomm/cloud-ai-containers):
  container images for Cloud AI workloads

## Getting in Contact

* [Report an Issue on GitHub](https://github.com/qualcomm/qaic-helm-charts/issues)

## License

qaic-helm-charts is licensed under the [BSD-3-Clause-Clear License](https://spdx.org/licenses/BSD-3-Clause-Clear.html). See [LICENSE.txt](LICENSE.txt) for the full license text.

Packaged `qaic-operator` charts also include third-party Helm charts that are
licensed under the Apache License, Version 2.0. See
[charts/qaic-operator/NOTICE](charts/qaic-operator/NOTICE).
