# AsteroidOS for the SM-R860: build experiment

Builds [AsteroidOS](https://asteroidos.org) for the Samsung Galaxy Watch 4 40 mm (SM-R860) from
[NoszonyLab/meta-fresh](https://github.com/NoszonyLab/meta-fresh), which supports the 44 mm SM-R870.

**Experimental. Nothing from here has been started on a watch. Do not install it.**
Unofficial: not connected with AsteroidOS, NoszonyLab or Samsung. Contains nothing of Samsung's.

- `sources.txt`: every layer, pinned to a commit
- `conf/freshbs.conf`: the machine, adapted from `fresh.conf` of meta-fresh
- `setup.sh`: fetches the sources and writes the configuration
- `.github/workflows/test.yml`: checks the configuration and measures a build with a time limit

GPL-2.0-or-later, see `COPYING`.
