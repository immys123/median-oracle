#!/usr/bin/env bash
set -euo pipefail

SOLC_BIN=${SOLC_BIN:-solc}
OUT_DIR=build
CHECK_ONLY=0

usage() {
  cat <<'USAGE'
Usage: scripts/compile.sh [--out DIR] [--solc PATH] [--check] [--help]

Options:
  --out DIR    write artifacts to DIR (default: build)
  --solc PATH  compiler binary (default: solc or SOLC_BIN)
  --check      compile to stdout only
  --help       show this message
USAGE
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --out)
      OUT_DIR=${2:?missing value for --out}
      shift 2
      ;;
    --solc)
      SOLC_BIN=${2:?missing value for --solc}
      shift 2
      ;;
    --check)
      CHECK_ONLY=1
      shift
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    *)
      printf 'unknown option: %s\n' "$1" >&2
      exit 2
      ;;
  esac
done

if ! command -v "$SOLC_BIN" >/dev/null 2>&1; then
  printf 'solc not found: %s\n' "$SOLC_BIN" >&2
  exit 127
fi

if [[ "$CHECK_ONLY" -eq 1 ]]; then
  "$SOLC_BIN" --version
  "$SOLC_BIN" --bin MedianOracle.sol >/dev/null
  printf 'syntax check passed\n'
  exit 0
fi

mkdir -p "$OUT_DIR"
"$SOLC_BIN" --bin --abi --optimize --output-dir "$OUT_DIR" MedianOracle.sol
printf 'artifacts written to %s\n' "$OUT_DIR"
