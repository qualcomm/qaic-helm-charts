<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# Contributing to qaic-helm-charts

Hi there!
We’re thrilled that you’d like to contribute to this project.
Your help is essential for keeping this project great and for making it better.

## Branching Strategy

In general, contributors should develop on branches based off of `main` and pull requests should be made against `main`.

## Submitting a pull request

1. Please read our [code of conduct](CODE-OF-CONDUCT.md) and [license](LICENSE.txt).
1. [Fork](https://github.com/qualcomm/qaic-helm-charts/fork) and clone the repository.

    ```bash
    git clone https://github.com/<username>/qaic-helm-charts.git
    ```

1. Create a new branch based on `main`:

    ```bash
    git checkout -b <my-branch-name> main
    ```

1. Create an upstream `remote` to make it easier to keep your branches up-to-date:

    ```bash
    git remote add upstream https://github.com/qualcomm/qaic-helm-charts.git
    ```

1. Make your changes and make sure `make lint` and `make docs-check` still pass.
1. Commit your changes using the [DCO](https://developercertificate.org/). You can attest to the DCO by commiting with the **-s** or **--signoff** options or manually adding the "Signed-off-by":

    ```bash
    git commit -s -m "Really useful commit message"
    ```

1. After committing your changes on the topic branch, sync it with the upstream branch:

    ```bash
    git pull --rebase upstream main
    ```

1. Push to your fork.

    ```bash
    git push -u origin <my-branch-name>
    ```

    The `-u` is shorthand for `--set-upstream`. This will set up the tracking reference so subsequent runs of `git push` or `git pull` can omit the remote and branch.

1. [Submit a pull request](https://github.com/qualcomm/qaic-helm-charts/pulls) from your branch to `main`.
1. Pat yourself on the back and wait for your pull request to be reviewed.

## Security Analysis of Pull Requests

To maintain the security and integrity of this project, all pull requests from external contributors are automatically scanned using [Semgrep](https://github.com/semgrep/semgrep) to detect insecure coding patterns and potential security flaws.

**Static Analysis with Semgrep:**  We use Semgrep to perform lightweight, fast static analysis on every PR. This helps identify risky code patterns and logic flaws early in the development process.

**Contributor Responsibility:** If any issues are flagged, contributors are expected to resolve them before the PR can be merged.

**Continuous Improvement:** Our Semgrep ruleset evolves over time to reflect best practices and emerging security concerns.

By submitting a PR, you agree to participate in this process and help us keep the project secure for everyone.


Here are a few things you can do that will increase the likelihood of your pull request to be accepted:

- Follow the existing style where possible, and the [Helm chart best practices](https://helm.sh/docs/chart_best_practices/).
- Render the chart with the values you changed (`helm template`) and check the output.
- Keep your change as focused as possible.
  If you want to make multiple independent changes, please consider submitting them as separate pull requests.
- Write a [good commit message](https://tbaggery.com/2008/04/19/a-note-about-git-commit-messages.html).
- It's a good idea to arrange a discussion with other developers to ensure there is consensus on large features, architecture changes, and other core code changes. PR reviews will go much faster when there are no surprises.

## Generated files

Some `qaic-operator` chart files are generated from the qaic-k8s operator
source. Do not edit them here:

| Chart file | Source in qaic-k8s |
|---|---|
| `charts/qaic-operator/crds/*.yaml` | `operator/config/crd/bases/*.yaml` |
| `charts/qaic-operator/templates/operator/rbac/role.yaml` | `operator/config/rbac/role.yaml` |

Sync is manual for now. To update the chart for an operator release
`vX.Y.Z`, from a qaic-k8s checkout:

```sh
git checkout vX.Y.Z
CHARTS=../qaic-helm-charts/charts/qaic-operator
rm -rf "$CHARTS/crds" && mkdir -p "$CHARTS/crds"
cp operator/config/crd/bases/*.yaml "$CHARTS/crds/"
cp operator/config/rbac/role.yaml "$CHARTS/templates/operator/rbac/role.yaml"
```

Then, in this repository:

1. Set `version` and `appVersion` in `charts/qaic-operator/Chart.yaml` to
   `X.Y.Z`.
2. Carry over any other chart changes made in qaic-k8s `charts/qaic-operator`
   since the previous release.
3. Update the chart version and image tags in `README.md` and `docs/`.
4. Run `make lint` and `make docs-check`, and open a pull request.

## Documentation

The pages in `docs/` are published to
<https://qualcomm.github.io/qaic-helm-charts/docs/>. When a change to `docs/`
is merged to `main`, the docs workflow copies the pages to the `gh-pages`
branch with `hack/stage-docs.sh`, and GitHub Pages renders the Markdown with
its default Jekyll theme.

- Link to other pages with relative links inside `docs/`, and to anything
  outside `docs/` with an absolute URL.
- Do not use `{{` or `{%`: Jekyll treats them as Liquid tags.
- The DRA example manifests are in `docs/dra-examples/manifests`. A page shows
  a manifest with a `<!-- manifest: <path> -->` comment before an empty
  `yaml` code block. Run `./hack/check-docs.py --fix` to fill in the code
  block after you change a manifest.

`make docs-check` checks these rules, the license headers, and the links.

## Subchart dependencies

- NFD comes from the upstream Helm repository pinned in `Chart.yaml`.
- KMM does not publish a chart repository; `hack/fetch-kmm-chart.sh`
  extracts the chart from a pinned upstream commit into `charts/.upstream/kmm`.
  To move to a new KMM release, update the pins in that script.

After changing either pin, run
`./hack/fetch-kmm-chart.sh && helm dependency update charts/qaic-operator` and
commit the new `Chart.lock`. Update the versions and sources in
`charts/qaic-operator/NOTICE` to match the new pins.
