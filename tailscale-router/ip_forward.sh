#!/bin/sh

# ==========================================================================
# Port Forwarding Manager
# ==========================================================================
# Add or remove entries below. Each entry forwards <inbound_port> on
# tailscale0 to <dest_ip>:<dest_port> on the internal network.
#
# Format: ip:internal_port:inbound_port
#   ip         - destination server on the internal LAN
#   internal   - port on the destination server
#   inbound    - port to expose on tailscale0
#
# Example:
#   192.168.10.1:8006:443    # Proxmox VE (tailscale :443 -> proxmox:8006)
# ==========================================================================

FORWARDS="
172.16.0.10:22:22
"

# --------------------------------------------------------------------------
# iptables variables (don't change these unless interfaces change)
# --------------------------------------------------------------------------
IN_IF="tailscale0"
OUT_IF="eth0"

# --------------------------------------------------------------------------
# Functions
# --------------------------------------------------------------------------
rule_exists() {
  # Usage: rule_exists table chain rule...
  # BusyBox iptables: -t table must come before the action
  local table="$1"
  shift
  if [ "$table" = "-" ]; then
    iptables -C "$@" >/dev/null 2>&1
  else
    iptables -t "$table" -C "$@" >/dev/null 2>&1
  fi
}

add_forward() {
  local dest_ip="$1"
  local dest_port="$2"
  local in_port="$3"

  echo "Setting up: $IN_IF :$in_port -> $dest_ip :$dest_port"

  rule_exists nat PREROUTING -i "$IN_IF" -p tcp --dport "$in_port"   -j DNAT   --to-destination "$dest_ip:$dest_port" ||
    iptables -t nat -A PREROUTING  -i "$IN_IF" -p tcp --dport "$in_port"   -j DNAT   --to-destination "$dest_ip:$dest_port"
  rule_exists - FORWARD -i "$IN_IF" -o "$OUT_IF" -p tcp -d "$dest_ip" --dport "$dest_port" -m conntrack --ctstate NEW,ESTABLISHED,RELATED -j ACCEPT ||
    iptables -A FORWARD            -i "$IN_IF" -o "$OUT_IF" -p tcp -d "$dest_ip" --dport "$dest_port" -m conntrack --ctstate NEW,ESTABLISHED,RELATED -j ACCEPT
  rule_exists - FORWARD -i "$OUT_IF" -o "$IN_IF" -p tcp -s "$dest_ip" --sport "$dest_port" -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT ||
    iptables -A FORWARD            -i "$OUT_IF" -o "$IN_IF" -p tcp -s "$dest_ip" --sport "$dest_port" -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
  rule_exists nat POSTROUTING -o "$OUT_IF" -p tcp -d "$dest_ip" --dport "$dest_port" -j MASQUERADE ||
    iptables -t nat -A POSTROUTING -o "$OUT_IF" -p tcp -d "$dest_ip" --dport "$dest_port" -j MASQUERADE
}

remove_forward() {
  local dest_ip="$1"
  local dest_port="$2"
  local in_port="$3"

  echo "Removing: $IN_IF :$in_port -> $dest_ip :$dest_port"

  iptables -t nat -D PREROUTING  -i "$IN_IF" -p tcp --dport "$in_port"   -j DNAT   --to-destination "$dest_ip:$dest_port" 2>/dev/null
  iptables -D FORWARD            -i "$IN_IF" -o "$OUT_IF" -p tcp -d "$dest_ip" --dport "$dest_port" -m conntrack --ctstate NEW,ESTABLISHED,RELATED -j ACCEPT 2>/dev/null
  iptables -D FORWARD            -i "$OUT_IF" -o "$IN_IF" -p tcp -s "$dest_ip" --sport "$dest_port" -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT 2>/dev/null
  iptables -t nat -D POSTROUTING -o "$OUT_IF" -p tcp -d "$dest_ip" --dport "$dest_port" -j MASQUERADE 2>/dev/null
}

list_forward() {
  echo "Current port forwards:"
  echo ""
  echo "PREROUTING (DNAT):"
  iptables -t nat -L PREROUTING -n -v 2>/dev/null || echo "  (unable to query - check permissions)"
}

# --------------------------------------------------------------------------
# Main
# --------------------------------------------------------------------------
parse_entry() {
  # Splits "ip:port:port" using cut (POSIX-safe)
  dest_ip=$(echo "$1" | cut -d: -f1)
  dest_port=$(echo "$1" | cut -d: -f2)
  in_port=$(echo "$1" | cut -d: -f3)
}

case "${1:-add}" in
  add)
    while IFS= read -r entry || [ -n "$entry" ]; do
      case "$entry" in
        \#*|"") continue ;;
      esac
      parse_entry "$entry"
      add_forward "$dest_ip" "$dest_port" "$in_port"
    done <<EOF
$FORWARDS
EOF
    ;;
  remove)
    while IFS= read -r entry || [ -n "$entry" ]; do
      case "$entry" in
        \#*|"") continue ;;
      esac
      parse_entry "$entry"
      remove_forward "$dest_ip" "$dest_port" "$in_port"
    done <<EOF
$FORWARDS
EOF
    ;;
  list)
    list_forward
    ;;
  *)
    echo "Usage: $0 {add|remove|list}"
    echo ""
    echo "  add    - Apply all port forwards (default)"
    echo "  remove - Remove all port forwards"
    echo "  list   - Show current port forwards"
    exit 1
    ;;
esac
