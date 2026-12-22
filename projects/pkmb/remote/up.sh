#!/usr/bin/env bash
# Build the game server's image and start it (deploy/docker-compose.yml in
# the pkmb repo); accounts and bots live in its pkmb-data volume, so a
# redeploy keeps them.
set -euo pipefail
. "$(dirname "$0")/_lib.sh"
REMOTE_DIR="${REMOTE_DIR/#\~/$HOME}"   # (a ~/ directory arrives unexpanded)
cd "$REMOTE_DIR/deploy" || fail "no deploy/ in $REMOTE_DIR — did the fetch step run?"
section "PKMB server"
[ -n "$DOMAIN" ] || fail "domain is empty — set it under Settings"
[ -n "$ADMIN_PASSWORD" ] || warn "admin.password is empty — transfer-code resets stay off"
umask 077
cat > .env <<ENV
DOMAIN=$DOMAIN
PORT=$PORT
NAME=$NAME
ADMIN_PASSWORD=$ADMIN_PASSWORD
SERVERS_URL=$SERVERS_URL
BIND=$([ "$TLS" = caddy ] && echo 127.0.0.1 || echo 0.0.0.0)
ENV
[ "$TLS" = caddy ] || info "tls none: :$PORT is open for the edge's proxy — firewall it to the edge only"
profile=(); [ "$TLS" = caddy ] && profile=(--profile tls)
[ "$TLS" = caddy ] || docker compose --profile tls rm -sf caddy >/dev/null 2>&1 || true   # (one left from a caddy run)
docker compose "${profile[@]}" up -d --build 2>&1   # (shown as it goes: the first build takes minutes)
for i in $(seq 1 30); do curl -fsS "http://127.0.0.1:$PORT/api/relay/accounts" >/dev/null 2>&1 && { success "game server up on :$PORT"; exit 0; }; sleep 1; done
fail "game server did not answer on :$PORT"
