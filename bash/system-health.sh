#!/usr/bin/env bash
# IT Support Toolkit - read-only system health report for Linux/macOS.
# Collects OS, uptime, load, memory, disk and top-process information.
# Nothing on the system is changed and no administrator rights are needed.
#
# Usage:
#   ./system-health.sh [--output report.txt]

set -u

OUTPUT=""

while [ $# -gt 0 ]; do
  case "$1" in
    --output)
      OUTPUT="${2:-}"
      shift 2
      ;;
    -h|--help)
      echo "Usage: $0 [--output report.txt]"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 2
      ;;
  esac
done

report() {
  echo "IT Support Toolkit - System Health ($(uname -s))"
  echo "Generated: $(date '+%Y-%m-%d %H:%M:%S')"
  echo "Host:      $(hostname)"
  echo "User:      $(id -un)"

  echo
  echo "== Operating system =="
  if [ -r /etc/os-release ]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    echo "OS:     ${PRETTY_NAME:-unknown}"
  elif [ "$(uname -s)" = "Darwin" ] && command -v sw_vers >/dev/null 2>&1; then
    echo "OS:     macOS $(sw_vers -productVersion) (build $(sw_vers -buildVersion))"
  fi
  echo "Kernel: $(uname -r) ($(uname -m))"
  if command -v uptime >/dev/null 2>&1; then
    echo "Uptime: $(uptime | sed 's/^ *//')"
  fi

  echo
  echo "== Memory =="
  if command -v free >/dev/null 2>&1; then
    free -h
  elif [ "$(uname -s)" = "Darwin" ]; then
    total_bytes="$(sysctl -n hw.memsize 2>/dev/null || echo 0)"
    echo "Total RAM: $((total_bytes / 1024 / 1024 / 1024)) GB"
    vm_stat 2>/dev/null | head -n 6
  else
    echo "Memory information not available on this system."
  fi

  echo
  echo "== Disks =="
  df -h 2>/dev/null | awk 'NR==1 || $1 ~ /^\// {print}'

  echo
  echo "== Top processes by memory =="
  if [ "$(uname -s)" = "Darwin" ]; then
    ps -Ao pid,pcpu,pmem,comm -r 2>/dev/null | head -n 9
  else
    ps -eo pid,pcpu,pmem,comm --sort=-pmem 2>/dev/null | head -n 9
  fi
}

if [ -n "$OUTPUT" ]; then
  mkdir -p "$(dirname "$OUTPUT")"
  report | tee "$OUTPUT"
  echo
  echo "Report saved to $OUTPUT"
else
  report
fi
