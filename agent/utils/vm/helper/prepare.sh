#!/usr/bin/env bash
set -euo pipefail

helper_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
mkdir -p "${helper_dir}/bin"

# GitHub release URL for KVM helper binaries (fallback when resource.fit2cloud.com is unreachable)
KVM_RELEASE_URL="https://github.com/fanling1970/my-1panel/releases/download/kvm-helper-v1.0/1panel-kvm-${ARCH}"

for arch in amd64 arm64; do
    target="${helper_dir}/bin/1panel-kvm-${arch}"
    if [ -s "${target}" ]; then
        continue
    fi
    download="${target}.download"
    trap 'rm -f "${download}"' EXIT

    downloaded=false

    # Try 1: resource.fit2cloud.com (primary source, may be unreachable from overseas runners)
    if curl --fail --location --retry 3 --connect-timeout 15 --max-time 120 \
        "https://resource.fit2cloud.com/1panel/resource/kvm/1panel-kvm-${arch}" \
        --output "${download}" 2>/dev/null; then
        if test -s "${download}"; then
            downloaded=true
        else
            rm -f "${download}"
        fi
    fi

    # Try 2: GitHub release (fallback, reliable from overseas runners)
    if [ "$downloaded" = false ]; then
        echo "resource.fit2cloud.com unavailable for 1panel-kvm-${arch}, trying GitHub release..." >&2
        if curl --fail --location --retry 3 --connect-timeout 15 --max-time 120 \
            -H "Accept: application/octet-stream" \
            "${KVM_RELEASE_URL}" \
            --output "${download}" 2>/dev/null; then
            if test -s "${download}"; then
                downloaded=true
            else
                rm -f "${download}"
            fi
        fi
    fi

    # Fail if neither source worked
    if [ "$downloaded" = false ]; then
        echo "ERROR: Failed to download 1panel-kvm-${arch} from both sources." >&2
        exit 1
    fi

    chmod 755 "${download}"
    mv "${download}" "${target}"
done
