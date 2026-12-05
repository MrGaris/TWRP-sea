#!/usr/bin/env bash
set -euo pipefail
missing=0
for cmd in git repo python3 make gcc g++ lz4 cpio sha256sum; do
  if command -v "$cmd" >/dev/null 2>&1; then
    printf 'OK   %-10s %s\n' "$cmd" "$(command -v "$cmd")"
  else
    printf 'MISS %-10s\n' "$cmd"
    missing=1
  fi
done
if command -v java >/dev/null 2>&1; then java -version 2>&1 | head -n 1; else echo "MISS java"; missing=1; fi
awk '/MemTotal/ {printf "RAM: %.1f GiB\n", $2/1024/1024}' /proc/meminfo
df -h .
if (( missing )); then echo "Build tools missing."; exit 1; fi
echo "Basic tools present; device compatibility is not validated."
