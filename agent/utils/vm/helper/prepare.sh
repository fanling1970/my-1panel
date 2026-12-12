#!/usr/bin/env bash
set -euo pipefail

helper_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
mkdir -p "${helper_dir}/bin"

for arch in amd64 arm64; do
    target="${helper_dir}/bin/1panel-kvm-${arch}"
    if [ -s "${target}" ]; then
        echo "  [skip] ${arch} binary already present" >&2
        continue
    fi

    download="${target}.download"
    trap 'rm -f "${download}"' EXIT

    # Try resource.fit2cloud.com with short timeout
    # This source may be unreachable from overseas GitHub Actions runners
    echo "  [downloading] 1panel-kvm-${arch} from resource.fit2cloud.com..." >&2
    if curl --fail --location --retry 2 --connect-timeout 10 --max-time 60 \
        "https://resource.fit2cloud.com/1panel/resource/kvm/1panel-kvm-${arch}" \
        --output "${download}" 2>/dev/null && test -s "${download}"; then
        echo "  [ok] 1panel-kvm-${arch}" >&2
        chmod 755 "${download}"
        mv "${download}" "${target}"
    else
        echo "  [warn] Failed to download 1panel-kvm-${arch} from resource.fit2cloud.com" >&2
        echo "  [warn] Please ensure the binary is present in agent/utils/vm/helper/bin/ before building" >&2
        rm -f "${download}"
        exit 1
    fi
done
