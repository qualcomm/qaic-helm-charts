<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# qaic-helm-charts

Helm charts for running Qualcomm® Cloud AI accelerators (QAIC) on Kubernetes.

| Chart | Description |
|---|---|
| [`qaic-operator`](charts/qaic-operator/README.md) | The QAIC operator: kernel module loading through KMM, optional NFD hardware discovery, and the DRA driver |

## Branches

**main**: Primary development branch. Contributors should develop submissions based on this branch, and submit pull requests to this branch.

## Requirements

- A Kubernetes cluster with nodes carrying Qualcomm Cloud AI accelerators
- Helm 3 or later
- cert-manager, if you enable the bundled Kernel Module Management (KMM) subchart

## Installation Instructions

Charts are published to a Helm repository hosted on GitHub Pages. Add the
repository, then install the chart:

```sh
helm repo add qaic https://qualcomm.github.io/qaic-helm-charts
helm repo update
helm install qaic-operator \
  qaic/qaic-operator \
  --version 0.2.1 \
  --namespace qaic-operator-system --create-namespace
```

Then point the operator's host-setup agent at the public images, as described
in [Use the public host-setup images](charts/qaic-operator/README.md#use-the-public-host-setup-images).
Operator 0.2.1 cannot take these images from the chart.

## Usage

List the chart values and CRDs:

```sh
helm show values qaic/qaic-operator --version 0.2.1
helm show crds qaic/qaic-operator --version 0.2.1
```

See each chart's README for its options.

### Versioning

A chart's `version` and `appVersion` match the release of the component it
deploys: `qaic-operator` 0.2.1 deploys operator 0.2.1.

## Development

```
charts/<chart>/   one directory per chart
hack/             helper scripts used by the Makefile
Makefile          dependencies, lint, package
```

```sh
make lint                            # fetch dependencies, lint, and render
make package                         # write dist/<chart>-<version>.tgz
```

To release a chart, bump `version` in its `Chart.yaml` and merge the change to
`main`. The release workflow publishes each new chart version as a GitHub
Release and adds it to the Helm repository index on the `gh-pages` branch.
Chart changes merged without a version bump are not published.

See [CONTRIBUTING.md](CONTRIBUTING.md) for the contribution process and for
how chart content is kept in sync with the component sources.

## Getting in Contact

* [Report an Issue on GitHub](../../issues)

## License

qaic-helm-charts is licensed under the [BSD-3-Clause-Clear License](https://spdx.org/licenses/BSD-3-Clause-Clear.html). See [LICENSE.txt](LICENSE.txt) for the full license text.

Packaged `qaic-operator` charts also include the upstream KMM and NFD Helm
charts, which are licensed under the Apache License, Version 2.0. See
[charts/qaic-operator/NOTICE](charts/qaic-operator/NOTICE).
