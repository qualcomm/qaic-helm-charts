<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# List of workflows and actions
This folder contains workflows that are helpful for maintaining a smooth and secure development process. The workflows should be enabled for open-source projects.

Workflows:
1. `qcom-preflight-checks.yml` - This workflow runs several preflight checks, including copyight, email, repolinter, and security checks.  See [qualcomm/qcom-actions](https://github.com/qualcomm/qcom-actions)
2. `lint.yml` - This workflow runs `make lint` on pull requests and pushes to `main`: it fetches the chart dependencies, runs `helm lint`, and renders each chart with and without its optional subcharts.
3. `release.yml` - This workflow runs on pushes to `main` that change `charts/`. It packages each chart and publishes every chart version that has no GitHub Release yet: it creates the release with the chart package attached and adds the version to `index.yaml` on the `gh-pages` branch, which GitHub Pages serves as the Helm repository.
4. `stale-issues.yaml` - This workflow will run daily and mark inactive Issues and PRs as stale with a comment and a label. It's currently configured to mark PRs and Issues as stale after 30 days. PRs are then auto-closed after an additional 5 days of inactivity. Adjust this workflow as needed.
