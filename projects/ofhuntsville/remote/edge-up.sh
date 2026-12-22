#!/usr/bin/env bash
set -euo pipefail
. "$(dirname "$0")/_lib.sh"
cd "$REMOTE_DIR/edge"
section "Edge: Caddy, PowerDNS, sync"
EDGE_IP="${EDGE_IP:-$TARGET_EDGE_HOST}"   # the edge server's own address, unless edge.ip says otherwise
[ -n "$EDGE_IP" ] || fail "edge.ip is empty and the edge host is not set"
umask 077
cat > .env <<ENV
ROOT_DOMAIN=$ROOT_DOMAIN
DNSAPI_HOST=$DNSAPI_HOST
ACME_EMAIL=$ACME_EMAIL
EDGE_IP=$EDGE_IP
ORIGIN=$ORIGIN
EDGE_TOKEN=$EDGE_TOKEN
PDNS_AUTH_API_KEY=$PDNS_AUTH_API_KEY
APEX_IP=$APEX_IP
WWW_CNAME=$WWW_CNAME
ENV
# Other apps' names routed through this edge (Caddyfile: import sites/*.caddy).
# PKMB's game server runs on the origin; its name comes here (pkmb.domain).
mkdir -p sites
if [ -n "${PKMB_DOMAIN:-}" ]; then
  printf '%s {\n\treverse_proxy %s\n}\n' "$PKMB_DOMAIN" "$PKMB_ORIGIN" > sites/pkmb.caddy
  success "$PKMB_DOMAIN → $PKMB_ORIGIN (PKMB)"
else rm -f sites/pkmb.caddy; fi
docker compose up -d --force-recreate 2>&1 | tail -n 5   # recreate: the Caddyfile is a single-file mount, which keeps the old file after a git update
sleep 4
./zone.sh && success "zone $ROOT_DOMAIN set" || warn "zone step failed — run edge/zone.sh by hand"
