---
title: "QAIC CDI generator"
---
<!--
Copyright (c) Qualcomm Technologies, Inc. and/or its subsidiaries.
SPDX-License-Identifier: BSD-3-Clause-Clear
-->

# QAIC CDI generator

DRA workloads do not need the standalone CDI generator: the DRA driver writes
a CDI specification for each claim. Use the generator to make QAIC devices
available to containers that run outside Kubernetes DRA, for example with
Docker.

Container Device Interface (CDI) describes to the runtime how to add a device
to the OCI specification of a container. CDI does not schedule or allocate
QAIC devices. In Kubernetes, the scheduler and the DRA driver decide which
device a container receives.

## Requirements

Each node must use one of these runtimes: containerd 2.x, containerd 1.7 with
CDI enabled, or CRI-O 1.28 or later. The CDI configuration and restart steps
depend on the runtime; follow the documentation of your runtime.

QAIC uses `/etc/cdi` for specifications that administrators manage and
`/var/run/cdi` for specifications that are generated at runtime, including the
specifications that the QAIC DRA driver writes for its claims. The runtime on
every node that runs QAIC workloads must see the directory. The QAIC devices
and their kernel driver must already be available.

## Generate the CDI specifications

The published image supports Linux `amd64` nodes:

```sh
docker pull ghcr.io/qualcomm/qaic-cdi-generator:0.3.1
```

Run the generator with access to the udev data, the group file, and the CDI
directory of the host:

```sh
docker run --rm --privileged \
  --volume /run/udev:/run/udev:ro \
  --volume /etc/group:/etc/group:ro \
  --volume /var/run/cdi:/var/run/cdi \
  ghcr.io/qualcomm/qaic-cdi-generator:0.3.1
```

The container runs the `generate` command by default, which creates one
specification for each detected SKU kind:

| SKU | CDI kind |
|---|---|
| `AI 80` | `qualcomm.com/ai80` |
| `AI 80 Ultra` | `qualcomm.com/ai80Ultra` |
| `AI 100` | `qualcomm.com/ai100` |
| `AI 100 Ultra` | `qualcomm.com/ai100Ultra` |
| `AI 100 Ultra Plus` | `qualcomm.com/ai100UltraPlus` |
| `AI200` | `qualcomm.com/ai200` |

Each detected kind is written to a file such as
`/var/run/cdi/qualcomm.com-ai100.yaml`. The file contains a numbered device for
each physical card, starting with `0`, and an `all` device that contains every
card of that kind. Card numbers can change when you generate the
specification again, so list the devices before you select one. Generation
overwrites the specifications of the detected kinds but does not remove the
files of kinds that are no longer present. Remove these files after you change
the hardware.

## List the generated devices

Run the generator in `list` mode to print the exact CDI device names. For a
device with several device nodes, it also shows their paths:

```sh
docker run --rm \
  --volume /var/run/cdi:/var/run/cdi:ro \
  ghcr.io/qualcomm/qaic-cdi-generator:0.3.1 \
  list
```

Use `list -v` to show whether the runtime dependencies are included, or
`list -vv` to print their mounts and environment variables. Check that the
Docker daemon found the generated specifications:

```sh
docker info --format json | jq .DiscoveredDevices
```

## Validate the specifications

```sh
cdi specs
cdi devices
cdi validate
```

`cdi specs` shows the specifications that are found, `cdi devices` lists the
CDI device names, and `cdi validate` checks the specifications. If the device
of a DRA claim is not visible, check the CDI output of the driver in
`/var/run/cdi` and the CDI search path of the runtime. If the claim itself is
pending, see [Expose devices with DRA](../dra-driver.md); CDI checks cannot
allocate a Kubernetes device.

## Run a device of each SKU kind

The following commands select device `0` of each SKU kind and show the
accelerator nodes in the container. Run only the command that matches the
hardware that `list` reports.

```sh
# PCIe 080
docker run --rm --device=qualcomm.com/ai80=0 docker.io/library/busybox:1.37 ls -l /dev/accel

# PCIe Ultra 080
docker run --rm --device=qualcomm.com/ai80Ultra=0 docker.io/library/busybox:1.37 ls -l /dev/accel

# PCIe, PCIe Pro, or PCIe Lite
docker run --rm --device=qualcomm.com/ai100=0 docker.io/library/busybox:1.37 ls -l /dev/accel

# PCIe Ultra
docker run --rm --device=qualcomm.com/ai100Ultra=0 docker.io/library/busybox:1.37 ls -l /dev/accel

# PCIe Ultra Plus
docker run --rm --device=qualcomm.com/ai100UltraPlus=0 docker.io/library/busybox:1.37 ls -l /dev/accel

# AI200 or VRTT
docker run --rm --device=qualcomm.com/ai200=0 docker.io/library/busybox:1.37 ls -l /dev/accel
```

Select `all` instead of a card number to add every card of one kind. For
example:

```sh
docker run --rm --device=qualcomm.com/ai100=all docker.io/library/busybox:1.37 ls -l /dev/accel
```

## Generate generic QAIC devices

The generic `qualcomm.com/qaic` kind has one device for each SoC, across all
supported SKUs. Generate it separately with `--qaic-kind-only`:

```sh
docker run --rm --privileged \
  --volume /run/udev:/run/udev:ro \
  --volume /etc/group:/etc/group:ro \
  --volume /var/run/cdi:/var/run/cdi \
  ghcr.io/qualcomm/qaic-cdi-generator:0.3.1 \
  generate --qaic-kind-only
```

This writes `/var/run/cdi/qualcomm.com-qaic.yaml`. It does not remove SKU
specifications that you generated before. List the `qualcomm.com/qaic`
devices as shown above.

```sh
# One SoC with QID 0
docker run --rm --device=qualcomm.com/qaic=0 docker.io/library/busybox:1.37 ls -l /dev/accel

# Every discovered SoC
docker run --rm --device=qualcomm.com/qaic=all docker.io/library/busybox:1.37 ls -l /dev/accel
```

## Mount the runtime dependencies

Use `--mount-runtime-deps` when the workload image does not include the QAIC
SDK and the shared libraries that `qaic-util` needs. The option adds these
container edits to every device in the generated specification:

- A read-only recursive bind mount of the `/opt/qti-aic` directory of the
  host, at the same path in the container.
- Read-only bind mounts of the shared libraries that
  `/opt/qti-aic/tools/qaic-util` and `libQAic.so` use. Each library is mounted
  one time.
- `QAIC_LIB=/opt/qti-aic/dev/lib/x86_64/libQAic.so` in the environment of the
  container.

The host SDK, including `/opt/qti-aic/tools/qaic-util`, must exist. Mount it
and the host library directory into the generator, so that it resolves the
dependencies from the host files:

```sh
docker run --rm --privileged \
  --volume /run/udev:/run/udev:ro \
  --volume /etc/group:/etc/group:ro \
  --volume /var/run/cdi:/var/run/cdi \
  --volume /opt/qti-aic:/opt/qti-aic:ro \
  --volume /lib:/lib:ro \
  ghcr.io/qualcomm/qaic-cdi-generator:0.3.1 \
  generate --mount-runtime-deps
```

This command adds the runtime dependencies to the SKU kinds. To generate the
generic kind with the same edits, use both options:

```sh
docker run --rm --privileged \
  --volume /run/udev:/run/udev:ro \
  --volume /etc/group:/etc/group:ro \
  --volume /var/run/cdi:/var/run/cdi \
  --volume /opt/qti-aic:/opt/qti-aic:ro \
  --volume /lib:/lib:ro \
  ghcr.io/qualcomm/qaic-cdi-generator:0.3.1 \
  generate --mount-runtime-deps --qaic-kind-only
```

If `qaic-util` uses libraries from another host directory, mount that
directory at the same path in the generator as well. The generated
specification records absolute host paths, so generate it again on each host
after you update or move the SDK or its libraries.

Inspect the generated edits with `list -v` or `list -vv`:

```sh
docker run --rm \
  --volume /var/run/cdi:/var/run/cdi:ro \
  ghcr.io/qualcomm/qaic-cdi-generator:0.3.1 \
  list -vv
```

After you generate a SKU specification, check that the SDK works from an image
that does not contain it. Replace the example device name with one that `list`
reports:

```sh
docker run --rm --device=qualcomm.com/ai80Ultra=0 --entrypoint /opt/qti-aic/tools/qaic-util docker.io/library/busybox:1.37
```

## Ownership and limits

The operator reconciles the QAIC resources. The DRA driver allocates devices
and writes a CDI specification for each claim. CDI only adds the selected
device to the OCI specification of the container. A valid CDI specification
does not prove that Kubernetes allocated a device or that the kernel module is
loaded.

[Documentation home](../README.md)
