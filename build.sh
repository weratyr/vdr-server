#!/bin/bash

imageTag=${imageTag:-"vdr-server"}
miniVers=${miniVers:-"false"}

if command -v docker >/dev/null 2>&1; then
    containerEngine=docker
elif command -v podman >/dev/null 2>&1; then
    containerEngine=podman
else
    printf 'Error: Docker or Podman is required to build this image.\n' >&2
    exit 127
fi

vdrVersion="$(curl -s 'https://aur.archlinux.org/cgit/aur.git/plain/PKGBUILD?h=vdr' | grep -i '^pkgver' | cut -d = -f 2 | tr -d '\r\n')"
if [[ -z "${vdrVersion}" ]]; then
    vdrVersion="$(curl -s 'https://raw.githubusercontent.com/archlinux/aur/vdr/PKGBUILD' | grep -i '^pkgver' | cut -d = -f 2 | tr -d '\r\n')"
fi
dateTime="$(date -u +'%Y-%m-%dT%H:%M:%SZ')"
vdrRevision="$(git ls-remote -t 'git://git.tvdr.de/vdr.git' "${vdrVersion}" | head -n1 | cut -f1 | tr -d '\r\n')"
if [[ "${containerEngine}" == "docker" ]]; then
    baseDigest="$(docker buildx imagetools inspect --format '{{.Manifest.Digest}}' menci/archlinuxarm:latest | tr -d '\r\n')"
else
    podman pull menci/archlinuxarm:latest || exit $?
    baseDigest="$(podman image inspect --format '{{.Digest}}' menci/archlinuxarm:latest | tr -d '\r\n')"
    if [[ -z "${baseDigest}" ]]; then
        printf 'Error: Could not determine the menci/archlinuxarm:latest image digest with Podman.\n' >&2
        exit 1
    fi
fi
vdr4archRevision="$(git ls-remote 'https://github.com/VDR4Arch/vdr4arch.git' HEAD | cut -f1 | tr -d '\r\n')"
ciplusRevision="$(git ls-remote 'https://github.com/lmaresch/vdr-ciplus.git' HEAD | cut -f1 | tr -d '\r\n')"
channellogosTags="$(git ls-remote --tags --sort=-version:refname --refs 'https://github.com/lapicidae/svg-channellogos.git')"
IFS=$'\t' read -r channellogosRevision _ <<< "$channellogosTags"

"${containerEngine}" build \
    "$@" \
    --tag "${imageTag}" \
    --build-arg miniVers="${miniVers}" \
    --build-arg baseDigest="${baseDigest}" \
    --build-arg dateTime="${dateTime}" \
    --build-arg vdrRevision="${vdrRevision}" \
    --build-arg vdrVersion="${vdrVersion}" \
    --build-arg vdr4archRevision="${vdr4archRevision}" \
    --build-arg ciplusRevision="${ciplusRevision}" \
    --build-arg channellogosRevision="${channellogosRevision}" \
    .
