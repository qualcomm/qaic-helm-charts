# qaic-helm-charts

Helm charts for running Qualcomm® Cloud AI accelerators (QAIC) on Kubernetes.

| Chart | Description |
|---|---|
| [`qaic-operator`](charts/qaic-operator/README.md) | The QAIC operator: kernel module loading through KMM, optional NFD hardware discovery, and the DRA driver |

## Branches

**main**: Primary development branch. Contributors should develop submissions based on this branch, and submit pull requests to this branch.

## Requirements

- A Kubernetes cluster with nodes carrying Qualcomm Cloud AI accelerators
- Helm with OCI registry support (Helm 3.8 or later)
- cert-manager, if you enable the bundled Kernel Module Management (KMM) subchart

## Installation Instructions

Charts are published as OCI artifacts to `ghcr.io`. No `helm repo add` is
needed:

```sh
helm install qaic-operator \
  oci://ghcr.io/PLACEHOLDER/charts/qaic-operator \
  --version 0.2.1 \
  --namespace qaic-operator-system --create-namespace
```

Then point the operator's host-setup agent at the public images, as described
in [Use the public host-setup images](charts/qaic-operator/README.md#use-the-public-host-setup-images).
Operator 0.2.1 cannot take these images from the chart.

## Usage

List the chart values and CRDs:

```sh
helm show values oci://ghcr.io/PLACEHOLDER/charts/qaic-operator --version 0.2.1
helm show crds oci://ghcr.io/PLACEHOLDER/charts/qaic-operator --version 0.2.1
```

See each chart's README for its options.

### Versioning

A chart's `version` and `appVersion` match the release of the component it
deploys: `qaic-operator` 0.2.1 deploys operator 0.2.1.

## Development

```
charts/<chart>/   one directory per chart
hack/             helper scripts used by the Makefile
Makefile          dependencies, lint, package, push
```

```sh
make lint                            # fetch dependencies, lint, and render
make package                         # write dist/<chart>-<version>.tgz
helm registry login ghcr.io
make push                            # push to oci://ghcr.io/PLACEHOLDER/charts
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for the contribution process and for
how chart content is kept in sync with the component sources.

## Getting in Contact

* [Report an Issue on GitHub](../../issues)

## License

The license for qaic-helm-charts is pending approval (LICENSE-TBD). See [LICENSE.txt](LICENSE.txt).
