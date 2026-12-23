#!/usr/bin/env bash
# build.sh <directory of setup.sh> <minutes>: build the image with a time limit.
# Sets the step output "state": done, more (time limit reached) or failed.
set -uo pipefail
top=${1:?} minutes=${2:?}
mkdir -p ~/logs ~/image
cd "$top/src/oe-core"
set +u; . ./oe-init-build-env ../../build > /dev/null; set -u
log=~/logs/build.log
(while sleep 300; do echo "$(date +%T) $(df -BG --output=used,avail / | tail -1) $(awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo)M $(grep -oE 'Running task [0-9]+ of [0-9]+' "$log" | tail -1)"; done | tee ~/logs/progress.log) &
sampler=$!
# All downloads first, so that a blocked server shows after minutes and not hours; a second
# try for passing trouble
fetched=0
for try in 1 2; do
    bitbake -k --runall=fetch asteroid-image > ~/logs/fetch.log 2>&1 && { fetched=1; break; }
    echo "download try $try failed:"; grep -E '^ERROR: Task .* failed' ~/logs/fetch.log | cut -c1-250
done
if [[ $fetched == 0 ]]; then
    kill $sampler; echo "state=failed" >> "$GITHUB_OUTPUT"
    grep -iE 'returned error|ERROR 40|timed out|mismatch' ~/logs/fetch.log | cut -c1-300 | sort -u | head -40
    exit 1
fi
echo "all downloads are there after $((SECONDS / 60)) minutes"
timeout -s INT -k 8m "$((minutes - SECONDS / 60))m" bitbake -k asteroid-image > "$log" 2>&1
rc=$?
kill $sampler 2>/dev/null
pkill -KILL -f bitbake-server 2>/dev/null
case $rc in
    0) state=done ;;
    124|137) state=more ;;   # stopped, or killed when a long task did not stop
    *) state=failed ;;
esac
# do not go on for hours when a recipe is broken
grep -qE '^ERROR: Task .* failed' "$log" && state=failed
echo "state=$state" >> "$GITHUB_OUTPUT"
echo "== $state (exit code $rc)"
grep -E 'Sstate summary|Tasks Summary|^Summary' "$log" | cut -c1-250
grep -oE 'Running task [0-9]+ of [0-9]+' "$log" | tail -1
grep -c 'task do_compile: Succeeded' "$log"
du -sh downloads sstate-cache tmp 2>/dev/null
grep -E '^ERROR' "$log" | cut -c1-300 | head -40
grep -oE 'Logfile of failure stored in: .*' "$log" | sed 's/.*in: //' | sort -u | while read -r f; do
    n=$(echo "${f#*/work/}" | tr / _); cp "$f" ~/logs/"$n.txt"
    echo "=== $n"; grep -v comparing "$f" | tail -50 | cut -c1-300
done
if [[ $state == done ]]; then
    d=tmp/deploy/images/freshbs
    ls -l "$d"
    for f in "$d"/asteroid-image-freshbs*.{ext4,manifest} "$d"/asteroid-image-freshbs*.testdata.json; do
        [[ -e $f ]] && cp -L "$f" ~/image/
    done
    (cd ~/image && sha256sum ./* > /tmp/sums && mv /tmp/sums SHA256SUMS && cat SHA256SUMS)
    ls ~/image/*.ext4 > /dev/null || exit 1
fi
[[ $state != failed ]]
