<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# qaic-operator Helm chart

The qaic-operator helm chart deploys the QAIC operator, which manages `QAICDriver`
resources to load the QAIC kernel modules on nodes carrying Qualcomm AI accelerators.

## Install from the Helm repository

The release chart is published to a Helm repository hosted on GitHub Pages.
Add the repository, then install the chart with the release version you want:

```sh
helm repo add qaic https://qualcomm.github.io/qaic-helm-charts
helm repo update
helm install qaic-operator \
  qaic/qaic-operator \
  --version <chart-version> \
  --namespace qaic-operator-system --create-namespace
```

The chart version matches the operator release. The chart pulls the matching
operator and DRA driver images from `ghcr.io/qualcomm`. The host-setup and CDI
generator images need one more step; see
[Use the public host-setup images](#use-the-public-host-setup-images). KMM and
NFD are optional dependencies and are disabled by default. cert-manager remains
an external prerequisite for KMM's webhook.

### Use the public host-setup images

The operator runs a host-setup agent on each QAIC node. Operator 0.2.1 has
built-in defaults for the host-setup and CDI generator images that point to a
registry that is not public, and the chart cannot change them. Set the public
images in the `QAICClusterConfig` singleton after the chart is installed and
before you create any `QAICDriver`:

```sh
kubectl apply -f - << 'EOF'
apiVersion: qaic.qualcomm.com/v1alpha1
kind: QAICClusterConfig
metadata:
  name: cluster
spec:
  hostSetup:
    image:
      repo: ghcr.io/qualcomm/qaic-host-setup
    cdiImage:
      repo: ghcr.io/qualcomm/qaic-cdi-generator
EOF
```

If the singleton already exists, add the images to it instead:

```sh
kubectl patch qaicclusterconfig cluster --type merge -p '{
  "spec": {"hostSetup": {
    "image": {"repo": "ghcr.io/qualcomm/qaic-host-setup"},
    "cdiImage": {"repo": "ghcr.io/qualcomm/qaic-cdi-generator"}}}}'
```

- Leave `tag` unset. The operator then uses its own version as the tag, so the
  images follow chart upgrades. Set `tag` or `digest` only to pin an image.
- `image` runs the host-setup containers, including the NFD labeler sidecar.
  `cdiImage` runs the CDI generator init container.
- A `QAICDriver` that sets its own `spec.hostSetup` replaces the cluster block
  entirely rather than merging with it. Such a driver must also set
  `spec.hostSetup.image` and `spec.hostSetup.cdiImage` to the values above.

To install the QAIC-configured upstream KMM v2.7.0 dependency, enable it during
installation:

```sh
helm install qaic-operator \
  qaic/qaic-operator \
  --version <chart-version> \
  --namespace qaic-operator-system --create-namespace \
  --set kernel-module-management.enabled=true
```

The bundled KMM uses the upstream KMM v2.7.0 images, pinned by digest, and
isolates managed firmware under `/var/lib/firmware`. It is installed in the
Helm release namespace, so set
`QAICClusterConfig.spec.kmm.namespace: qaic-operator-system` for the command
above. Leave it disabled when KMM is already installed, and set that field to
the external KMM namespace instead.

> [!WARNING]
> The upstream v2.7.0 worker runs as a non-root user, and KMM v2.7.0 does not
> apply `worker.runAsUser` when it loads firmware. Every QAIC driver load
> includes firmware, so the worker fails when it sets the kernel firmware path.
> Until the chart moves to KMM v2.8, set
> `kernel-module-management.controller.workerImage` to a worker image that runs
> as root. The upstream image with `USER 0:0` added is enough:
>
> ```dockerfile
> FROM gcr.io/k8s-staging-kmm/kernel-module-management-worker@sha256:5237c1d570525c0f5de0ca2dcb0f4dda7dfd838b71a02830e821992255af5678
> USER 0:0
> ```

To let the operator discover QAIC hardware with `enrollment.mode: Auto`, enable
the bundled, QAIC-configured NFD subchart during installation:

```sh
helm install qaic-operator \
  qaic/qaic-operator \
  --version <chart-version> \
  --namespace qaic-operator-system --create-namespace \
  --set node-feature-discovery.enabled=true
```

Leave the NFD subchart disabled, its default, when you use
`enrollment.mode: Selector` or an existing NFD installation.

Verify the release:

```sh
helm status qaic-operator --namespace qaic-operator-system
kubectl get pods --namespace qaic-operator-system
```

## Node Feature Discovery (NFD)

NFD is required only when using `enrollment.mode: Auto` in a `QAICDriver`
CR. In that mode the operator applies a `NodeFeatureRule` that labels nodes
carrying QAIC hardware, and then auto-enrolls those nodes for kernel module loading.
Selector mode (`enrollment.mode: Selector`) needs no NFD at all.

The chart also installs the `QAICClusterConfig` CRD. The singleton must be
named `cluster`; KMM and NFD are external by default. Enabling the KMM Helm
dependency is an installation convenience and does not implement
`spec.kmm.mode: Managed`; configure the singleton with external KMM mode. Set
`spec.exposure.draDriver.mode: Auto` or `Managed` only when the operator should
own the DRA driver operands.

### Monitoring

The operator's own controller metrics are disabled by default. Configure them
under `monitoring.operator` in the chart values:

```yaml
monitoring:
  operator:
    enabled: true
    port: 8443
    secure: false
    serviceMonitor:
      enabled: true
```

These chart values expose and optionally monitor metrics emitted by the
qaic-operator controller. They are separate from QAICDriver telemetry
monitoring, which is configured in the `QAICDriver` or `QAICClusterConfig`
resource under `spec.monitoring` (for example,
`spec.monitoring.serviceMonitor: Managed`).

### Option 1: bring your own NFD

If NFD is already installed in the cluster, no further action is needed. The
operator will use whichever NFD instance is already running. The NFD version
must serve the `nfd.k8s-sigs.io` API group (upstream NFD ≥ 0.14).

If you need to install NFD yourself, use the following values to ensure QAIC
hardware is discovered correctly:

```sh
cat << 'EOF' > nfd-values.yaml
worker:
  config:
    sources:
      pci:
        # Upstream default is ["03", "0b40", "12"]. Class ff00 covers cards
        # still in SBL pre-boot; class 12 covers booted cards.
        deviceClassWhitelist:
          - "03"
          - "0b40"
          - "12"
          - "ff00"
      kernel:
        # Restricts published kernel config labels to QAIC-relevant options.
        configOpts:
          - NO_HZ
          - NO_HZ_IDLE
          - NO_HZ_FULL
          - PREEMPT
          - DRM_ACCEL_QAIC
          - MHI_BUS
          - QRTR
EOF
```

Then install NFD with:

```sh
helm install nfd oci://registry.k8s.io/nfd/charts/node-feature-discovery \
  --namespace node-feature-discovery --create-namespace \
  --values nfd-values.yaml
```

### Option 2: bundled NFD subchart

The chart includes NFD as an optional subchart, pre-configured for QAIC
hardware discovery. This is the recommended path:

```sh
helm install qaic-operator \
  qaic/qaic-operator \
  --version <chart-version> \
  --namespace qaic-operator-system --create-namespace \
  --set node-feature-discovery.enabled=true
```
