#!/usr/bin/env bash
export VCPKG_ROOT="${VCPKG_ROOT:-/opt/artifacts/vcpkg}"
export VCPKGRS_TRIPLET=arm-neon-android
cargo ndk --platform 21 --target armv7-linux-androideabi build --locked --release --features flutter
