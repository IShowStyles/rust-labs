#!/bin/sh
set -eu

ROOT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"

usage() {
    cat <<'EOF'
Usage: sh scripts/labN.sh [action]

Available wrappers:
  lab1.sh  - Raspberry Pi lab 1
  lab2.sh  - Raspberry Pi lab 2
  lab3.sh  - chainloader / debug flow on top of lab02_rpi3_rtos
  lab4.sh  - exception smoke flow on top of lab02_rpi3_rtos
  lab5.sh  - EV3 C scaffold
  lab6.sh  - Windows KMDF scaffold info
  lab7.sh  - Linux kernel module
  lab8.sh  - Java NoobChain
EOF
}

run_make() {
    cd "$ROOT_DIR"
    exec make "$@"
}

run_docker_make() {
    cd "$ROOT_DIR"
    exec docker compose run --rm lab make "$@"
}

run_qemu_target() {
    if command -v qemu-system-aarch64 >/dev/null 2>&1; then
        run_make "$@"
    fi

    if command -v docker >/dev/null 2>&1; then
        echo "qemu-system-aarch64 is not installed locally; using docker compose fallback." >&2
        run_docker_make "$@"
    fi

    echo "qemu-system-aarch64 is not installed locally and docker is unavailable." >&2
    exit 1
}

run_lab01() {
    action="${1:-qemu}"
    case "$action" in
        build) run_make lab1 ;;
        qemu|run) run_qemu_target LAB=lab01_rpi3_rtos qemu ;;
        check) exec cargo check --target aarch64-unknown-none-softfloat --manifest-path "$ROOT_DIR/lab01_rpi3_rtos/Cargo.toml" ;;
        *)
            echo "lab1 actions: build | qemu | run | check" >&2
            exit 2
            ;;
    esac
}

run_lab02() {
    action="${1:-qemu}"
    case "$action" in
        build) run_make lab2 ;;
        qemu|run) run_qemu_target qemu ;;
        check) run_make check ;;
        *)
            echo "lab2 actions: build | qemu | run | check" >&2
            exit 2
            ;;
    esac
}

run_lab03() {
    action="${1:-run}"
    case "$action" in
        build) run_make chainloader ;;
        run)
            if [ -n "${DEV_SERIAL:-}" ]; then
                run_make chainboot
            fi
            cd "$ROOT_DIR"
            echo "DEV_SERIAL is not set; building chainloader only." >&2
            exec make chainloader
            ;;
        chainboot|jtagboot|openocd|gdb|gdb-opt0|exception-smoke|qemu-smoke)
            case "$action" in
                qemu-smoke) run_make qemu-exception-smoke ;;
                *) run_make "$action" ;;
            esac
            ;;
        *)
            echo "lab3 actions: build | run | chainboot | jtagboot | openocd | gdb | gdb-opt0 | exception-smoke | qemu-smoke" >&2
            exit 2
            ;;
    esac
}

run_lab04() {
    action="${1:-qemu}"
    case "$action" in
        build) run_make exception-smoke ;;
        qemu|run) run_qemu_target qemu-exception-smoke ;;
        *)
            echo "lab4 actions: build | qemu | run" >&2
            exit 2
            ;;
    esac
}

run_lab05() {
    action="${1:-build}"
    case "$action" in
        build|run) run_make lab5 ;;
        clean) run_make lab5-clean ;;
        deploy) run_make lab5-deploy ;;
        *)
            echo "lab5 actions: build | run | clean | deploy" >&2
            exit 2
            ;;
    esac
}

run_lab06() {
    action="${1:-info}"
    case "$action" in
        info|run) run_make lab6 ;;
        *)
            echo "lab6 actions: info | run" >&2
            exit 2
            ;;
    esac
}

run_lab07() {
    action="${1:-test}"
    case "$action" in
        build|all) run_make lab7 ;;
        test|run) run_make lab7-test ;;
        clean) run_make lab7-clean ;;
        load) run_make lab7-load ;;
        unload) run_make lab7-unload ;;
        node) run_make lab7-node ;;
        *)
            echo "lab7 actions: build | all | test | run | clean | load | unload | node" >&2
            exit 2
            ;;
    esac
}

run_lab08() {
    action="${1:-run}"
    case "$action" in
        build) exec make -C "$ROOT_DIR/lab08_noobchain" build ;;
        run) exec make -C "$ROOT_DIR/lab08_noobchain" run ;;
        test) exec make -C "$ROOT_DIR/lab08_noobchain" test ;;
        clean) exec make -C "$ROOT_DIR/lab08_noobchain" clean ;;
        *)
            echo "lab8 actions: build | run | test | clean" >&2
            exit 2
            ;;
    esac
}

lab_name="${1:-}"
action="${2:-}"

case "$lab_name" in
    lab1) run_lab01 "$action" ;;
    lab2) run_lab02 "$action" ;;
    lab3) run_lab03 "$action" ;;
    lab4) run_lab04 "$action" ;;
    lab5) run_lab05 "$action" ;;
    lab6) run_lab06 "$action" ;;
    lab7) run_lab07 "$action" ;;
    lab8) run_lab08 "$action" ;;
    ""|-h|--help|help)
        usage
        ;;
    *)
        echo "Unknown lab: $lab_name" >&2
        usage >&2
        exit 2
        ;;
esac
