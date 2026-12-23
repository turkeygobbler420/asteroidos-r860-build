#!/usr/bin/env bash
# Fetch the pinned sources to $1/src and write the build configuration to $1/build.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
top=$(realpath -m "${1:?build directory}")
mkdir -p "$top/src" "$top/build/conf"
while read -r dir url branch commit; do
    [[ -z $dir || $dir == \#* ]] && continue
    # with history: the recipes of the app layers fetch from these clones
    [[ -d $top/src/$dir/.git ]] || git clone -q "$url" "$top/src/$dir"
    # the app layers build the branch "main" of their own clone
    git -C "$top/src/$dir" checkout -q -B main "$commit"
    [[ $(git -C "$top/src/$dir" rev-parse HEAD) == "$commit" ]]
    echo "$dir $commit"
done < "$here/sources.txt"
cp "$here/conf/freshbs.conf" "$top/src/meta-fresh/conf/machine/"

cat > "$top/build/conf/local.conf" <<EOF
MACHINE = "freshbs"
DISTRO = "asteroid"
PACKAGE_CLASSES = "package_ipk"
INHERIT += "rm_work"
BB_NUMBER_THREADS = "$(nproc)"
PARALLEL_MAKE = "-j$(nproc)"

# zlib.net answers GitHub's machines with a web page. The recipe's checksum still applies.
PREMIRRORS:prepend:pn-zlib = "https://zlib.net/ http://downloads.yoctoproject.org/mirror/sources/ "
PREMIRRORS:prepend:pn-zlib-native = "https://zlib.net/ http://downloads.yoctoproject.org/mirror/sources/ "
PREMIRRORS:prepend:pn-nativesdk-zlib = "https://zlib.net/ http://downloads.yoctoproject.org/mirror/sources/ "

# KDE's server refuses GitHub's machines: use KDE's GitHub mirror. The commit is pinned by the recipe.
PREMIRRORS:prepend:pn-extra-cmake-modules = "git://invent.kde.org/frameworks/extra-cmake-modules.git git://github.com/KDE/extra-cmake-modules.git;protocol=https "
PREMIRRORS:prepend:pn-extra-cmake-modules-native = "git://invent.kde.org/frameworks/extra-cmake-modules.git git://github.com/KDE/extra-cmake-modules.git;protocol=https "

# The server with the word lists of the gesture keyboard is down (2026-12-22): left out,
# with its layer, until it is back.
IMAGE_INSTALL:remove = "glide-keyboard"
EOF
{
    echo 'BBPATH = "${TOPDIR}"'
    echo 'BBFILES ?= ""'
    echo 'BBLAYERS = " \'
    for l in oe-core/meta meta-qt6 meta-asteroid meta-asteroid-community \
             meta-openembedded/meta-{oe,multimedia,gnome,networking,python,filesystems} \
             meta-smartphone/meta-android meta-clang meta-virtualization \
             meta-fresh asteroid-ride/layer asteroid-phone-link/layer; do
        [[ -f $top/src/$l/conf/layer.conf ]] || { echo "no layer: $l" >&2; exit 1; }
        echo "  $top/src/$l \\"
    done
    echo '"'
} > "$top/build/conf/bblayers.conf"
