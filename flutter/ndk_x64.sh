#!/usr/bin/env bash
export VCPKG_ROOT="${VCPKG_ROOT:-/opt/artifacts/vcpkg}"
export VCPKGRS_TRIPLET=x64-android
cargo ndk --platform 21 --target x86_64-linux-android build --locked --release --features flutter
