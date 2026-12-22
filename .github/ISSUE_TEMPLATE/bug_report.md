---
name: Bug report
about: Create a report to help us improve
title: ''
labels: ''
assignees: ''

---

<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

**Describe the bug**
A clear and concise description of what the bug is.

**To Reproduce**
Steps to reproduce the behavior:
1. The `helm install` or `helm upgrade` command you ran
2. The values you set (`--set` flags or a values file, with secrets removed)
3. The error or unexpected resource state

**Expected behavior**
A clear and concise description of what you expected to happen.

**Environment (please complete the following information):**
 - Chart and version: [e.g. qaic-operator 0.3.1]
 - Helm version: [output of `helm version --short`]
 - Kubernetes version and distribution: [e.g. v1.34, kubeadm]
 - Node OS and kernel: [e.g. Ubuntu 24.04, 6.8.0]
 - Subcharts enabled: [KMM, NFD, or none]

**Logs**
Relevant operator or pod logs, e.g. `kubectl logs -n qaic-operator-system deploy/qaic-operator`.

**Additional context**
Add any other context about the problem here.