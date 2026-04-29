#!/bin/sh
set -eu

LAB7_DIR="$(CDPATH= cd -- "$(dirname -- "$0")/../lab07_linux_module" && pwd)"
exec make -C "$LAB7_DIR" "$@"
