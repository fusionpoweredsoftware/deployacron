#!/usr/bin/env bash
# On the edge (the public machine): add this server's domain to the Caddy
# already running there, as its own file in that Caddy's sites/ folder
# (its Caddyfile has `import sites/*.caddy`), then reload it. Nothing else
# on the edge is touched. With tls caddy (no edge), this step does nothing.
set -euo pipefail
. "$(dirname "$0")/_lib.sh"
section "Edge: route $DOMAIN"
[ "$TLS" = caddy ] && { info "tls caddy: the server answers for itself, no edge route"; exit 0; }
[ -n "$DOMAIN" ] || fail "domain is empty — set it under Variables"
names=$(docker ps --format '{{.Names}}'); c=$(echo "$names" | grep -m1 'edge-caddy' || echo "$names" | grep -m1 caddy || true)
[ -n "$c" ] || fail "no Caddy container running on this edge"
dir=$(docker inspect -f '{{range .Mounts}}{{if eq .Destination "/etc/caddy/sites"}}{{.Source}}{{end}}{{end}}' "$c")
if [ -n "$dir" ]; then
  # Its Caddyfile imports sites/*.caddy: a file of our own, kept across restarts.
  printf '%s {\n\treverse_proxy %s\n}\n' "$DOMAIN" "$CORE" > "$dir/pkmb.caddy"
  docker exec "$c" caddy reload --config /etc/caddy/Caddyfile --adapter caddyfile 2>&1 | tail -n 3
  success "$DOMAIN → $CORE ($dir/pkmb.caddy, $c reloaded)"
  exit 0
fi
# Otherwise: added to the running Caddy through its admin API, nothing on
# disk touched. (A restart of that Caddy drops it; the next pkmb deploy puts
# it back.)
have python3 || fail "python3 is needed on the edge"
cfg=$(docker exec "$c" wget -qO- http://localhost:2019/config/) || fail "could not read $c's config (admin API on :2019)"
new=$(printf '%s' "$cfg" | DOMAIN="$DOMAIN" CORE="$CORE" python3 "$(dirname "$0")/caddy-route.py") || fail "could not add the route"
printf '%s' "$new" | docker exec -i "$c" sh -c 'cat > /tmp/pkmb-caddy.json && wget -qO- --header "Content-Type: application/json" --post-file /tmp/pkmb-caddy.json http://localhost:2019/load' \
  || fail "$c refused the new config"
success "$DOMAIN → $CORE added to $c (its certificate comes within a minute)"
