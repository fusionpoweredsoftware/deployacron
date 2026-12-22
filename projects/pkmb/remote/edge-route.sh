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
[ -n "$dir" ] || fail "$c has no sites/ folder (its Caddyfile needs: import sites/*.caddy, with ./sites mounted at /etc/caddy/sites)"
printf '%s {\n\treverse_proxy %s\n}\n' "$DOMAIN" "$CORE" > "$dir/pkmb.caddy"
success "$DOMAIN → $CORE written to $dir/pkmb.caddy"
docker exec "$c" caddy reload --config /etc/caddy/Caddyfile --adapter caddyfile 2>&1 | tail -n 3
success "Caddy reloaded ($c)"
