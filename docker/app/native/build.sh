#!/usr/bin/env bash
# Rebuilds lib/x86_64/libdriftwood.so from driftwood_native.c.
#
# This .so is a static-analysis artifact (README: "never executed on a
# device in this challenge"), so it's a plain x86_64 ELF .so built with
# the host's own gcc, not a real Android NDK/bionic build -- nothing in
# this challenge depends on it actually running on Android. Run this
# whenever driftwood_native.c changes; the built .so is committed
# straight into docker/app/lib/x86_64/ since there's no Docker build
# step that compiles it (the Dockerfile just zips up the prebuilt .so
# into the APK).
set -euo pipefail
cd "$(dirname "$0")"
gcc -O2 -shared -fPIC -o ../lib/x86_64/libdriftwood.so driftwood_native.c
echo "Built ../lib/x86_64/libdriftwood.so"
