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
operator image from `ghcr.io/qualcomm` and sets the DRA driver, host-setup, and
CDI generator images that the operator deploys to the same release under
`ghcr.io/qualcomm`. KMM and NFD are optional dependencies and are disabled by
default. cert-manager remains an external prerequisite for KMM's webhook.

To install the QAIC-configured upstream KMM v2.8.0 dependency, enable it during
installation:

```sh
helm install qaic-operator \
  qaic/qaic-operator \
  --version <chart-version> \
  --namespace qaic-operator-system --create-namespace \
  --set kernel-module-management.enabled=true
```

The bundled KMM uses the upstream KMM v2.8.0 images, pinned by digest, runs the
upstream worker as root, and isolates managed firmware under
`/var/lib/firmware`. It is installed in the Helm release namespace, so set
`QAICClusterConfig.spec.kmm.namespace: qaic-operator-system` for the command
above. Leave it disabled when KMM is already installed, and set that field to
the external KMM namespace instead.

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
own the DRA driver operands. Like `devicePlugin`, the singleton's `draDriver` is
a default: a `QAICDriver` that sets `spec.exposure` owns the whole block, and the
operator runs one DRA DaemonSet per pool in its operand namespace.
`draDriver.deviceClasses` is cluster-wide and only read from the singleton. The
operator applies the DeviceClasses and the shared `qaic-dra-driver` ClusterRole
while any pool runs an operator-managed DRA driver, and deletes them when none
does, unless the singleton's `draDriver.mode` is `External`.

### Splitting Claims

A ResourceClaim holds at most 32 devices. If a pod requests more than that
via DRA extended resources, then it will fail to schedule.

When `splitClaims.enabled=true`, these requests are automatically split into
several claims, each with a max size of 32 devices. Only pods within the
namespaces set in `splitClaims.namespaces` will be split. The chart will create
ResourceClaimTemplates within those namespaces.

```sh
helm upgrade --install qaic-operator qaic/qaic-operator \
  --namespace qaic-operator-system \
  --set splitClaims.enabled=true \
  --set 'splitClaims.namespaces={default,inference}'
```

Claim splitting is disabled by default. When enabled without
`splitClaims.namespaces`, it applies to the `default` namespace. This feature
requires Kubernetes 1.36 or later.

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
