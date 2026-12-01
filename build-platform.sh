#!/usr/bin/env bash
# Build the Rust host and install it as platform/targets/<target>/libhost.a.
set -euo pipefail
cd "$(dirname "$0")"

case "$(uname -s)-$(uname -m)" in
  Darwin-x86_64) target=x64mac ;;
  Darwin-arm64)  target=arm64mac ;;
  *) echo "unsupported host platform: $(uname -s)-$(uname -m)" >&2; exit 1 ;;
esac

cargo build --release --lib --manifest-path host/Cargo.toml
target_dir=$(cargo metadata --format-version 1 --no-deps --manifest-path host/Cargo.toml \
  | sed -E 's/.*"target_directory":"([^"]*)".*/\1/')

mkdir -p "platform/targets/$target"
cp "$target_dir/release/libhost.a" "platform/targets/$target/libhost.a"
echo "Installed platform/targets/$target/libhost.a"
