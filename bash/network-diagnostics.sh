#!/usr/bin/env bash
# IT Support Toolkit - read-only network diagnostics for Linux/macOS.
# Checks IP configuration, default gateway reachability, DNS resolution
# and HTTPS connectivity, in that order, so a failure points at the layer
# that is broken: device, local network, DNS, or internet service.
# Nothing on the system is changed and no administrator rights are needed.
#
# Usage:
#   ./network-diagnostics.sh [--target host] [--output report.txt]

set -u

TARGET="example.com"
OUTPUT=""

while [ $# -gt 0 ]; do
  case "$1" in
    --target)
      TARGET="${2:-}"
      shift 2
      ;;
    --output)
      OUTPUT="${2:-}"
      shift 2
      ;;
    -h|--help)
      echo "Usage: $0 [--target host] [--output report.txt]"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 2
      ;;
  esac
done

gateway() {
  if command -v ip >/dev/null 2>&1; then
    ip route show default 2>/dev/null | awk '{print $3; exit}'
  elif [ "$(uname -s)" = "Darwin" ]; then
    route -n get default 2>/dev/null | awk '/gateway:/ {print $2; exit}'
  fi
}

report() {
  echo "IT Support Toolkit - Network Diagnostics ($(uname -s))"
  echo "Generated: $(date '+%Y-%m-%d %H:%M:%S')"
  echo "Host:      $(hostname)"
  echo "Target:    $TARGET"

  echo
  echo "== IP configuration =="
  if command -v ip >/dev/null 2>&1; then
    ip -brief address show 2>/dev/null
  elif command -v ifconfig >/dev/null 2>&1; then
    ifconfig 2>/dev/null | grep -E '^[a-z0-9]+:|inet ' 
  else
    echo "No ip/ifconfig tool available."
  fi
  if [ -r /etc/resolv.conf ]; then
    grep -E '^nameserver' /etc/resolv.conf || echo "No DNS servers in /etc/resolv.conf"
  fi

  echo
  echo "== Default gateway reachability =="
  gw="$(gateway)"
  if [ -z "${gw:-}" ]; then
    echo "No default gateway configured - check cable/Wi-Fi and DHCP."
  elif ping -c 2 -W 2 "$gw" >/dev/null 2>&1 || ping -c 2 "$gw" >/dev/null 2>&1; then
    echo "Gateway $gw: reachable"
  else
    echo "Gateway $gw: NOT reachable"
  fi

  echo
  echo "== DNS resolution =="
  resolved=""
  if command -v getent >/dev/null 2>&1; then
    resolved="$(getent hosts "$TARGET" 2>/dev/null | awk '{print $1}' | sort -u)"
  fi
  if [ -z "$resolved" ] && command -v nslookup >/dev/null 2>&1; then
    resolved="$(nslookup "$TARGET" 2>/dev/null | awk '/^Address: / {print $2}' | grep -v '#')"
  fi
  if [ -z "$resolved" ] && command -v dig >/dev/null 2>&1; then
    resolved="$(dig +short "$TARGET" 2>/dev/null)"
  fi
  if [ -n "$resolved" ]; then
    echo "$resolved" | while IFS= read -r address; do
      [ -n "$address" ] && echo "$TARGET -> $address"
    done
  else
    echo "DNS resolution failed for $TARGET"
  fi

  echo
  echo "== HTTPS connectivity =="
  if command -v curl >/dev/null 2>&1; then
    code="$(curl -sI -o /dev/null -w '%{http_code}' --max-time 10 "https://$TARGET" 2>/dev/null || echo 000)"
    if [ "$code" = "000" ]; then
      echo "HTTPS request to https://$TARGET failed"
    else
      echo "https://$TARGET responded with HTTP $code"
    fi
  else
    echo "curl not available; HTTPS check skipped."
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
