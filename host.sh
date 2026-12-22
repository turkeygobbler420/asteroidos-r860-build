#!/usr/bin/env bash
# Prepare a GitHub runner: free disk space, install what BitBake needs.
set -euo pipefail
df -h / /mnt
sudo rm -rf /usr/share/dotnet /usr/local/lib/android /opt/ghc /usr/local/.ghcup \
    /opt/hostedtoolcache /usr/share/swift /usr/local/share/boost /usr/local/share/powershell &
sudo apt-get update -q
sudo DEBIAN_FRONTEND=noninteractive apt-get install -qy --no-install-recommends \
    build-essential chrpath cpio debianutils diffstat file gawk git iputils-ping \
    libacl1 locales lz4 python3 python3-git python3-jinja2 python3-pexpect python3-pip \
    python3-subunit socat texinfo unzip wget xz-utils zstd > /dev/null
wait
sudo locale-gen en_US.UTF-8
# BitBake isolates tasks from the network with user namespaces
sudo sysctl -w kernel.apparmor_restrict_unprivileged_userns=0
df -h / /mnt; free -h; nproc
