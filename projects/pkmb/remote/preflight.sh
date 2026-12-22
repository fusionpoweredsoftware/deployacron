#!/usr/bin/env bash
# Findings only: what this server needs before the game server can run.
set -u
. "$(dirname "$0")/_lib.sh"
section "Preflight"
info "host: $(hostname)  $(uname -sr)   user: $(id -un)   dir: $REMOTE_DIR"
have docker && docker compose version >/dev/null 2>&1 && success "docker compose present" || warn "docker compose missing — press Install prerequisites"
have tmux || warn "tmux not found — the troubleshooter runs inside it"
[ -n "${DOMAIN:-}" ] && success "domain $DOMAIN" || warn "domain is empty — set it under Settings"
busy() { ss -ltnu 2>/dev/null | awk '{print $5}' | grep -Eq "[:.]$1\$"; }
ours() { docker ps --format '{{.Names}}' 2>/dev/null | grep -q "^pkmb-$1"; }
if busy "${PORT:-8000}" && ! ours pkmb; then warn "port ${PORT:-8000} is taken by something else — change port"
else success "port ${PORT:-8000} free (or ours)"; fi
if [ "${TLS:-caddy}" = caddy ]; then
  for p in 80 443; do busy $p && ! ours caddy && warn "port $p is taken — set tls to none and proxy to :${PORT:-8000} yourself" || success "port $p ok"; done
fi
exit 0
