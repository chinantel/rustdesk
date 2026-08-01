#!/usr/bin/env bash
export VCPKG_ROOT="${VCPKG_ROOT:-/opt/artifacts/vcpkg}"
export VCPKGRS_TRIPLET=arm64-android
cargo ndk --platform 21 --target aarch64-linux-android build --locked --release --features flutter
