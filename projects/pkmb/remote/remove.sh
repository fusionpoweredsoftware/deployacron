#!/usr/bin/env bash
# Stops the PKMB container and deletes its folder on the core.
d="${REMOTE_DIR/#\~/$HOME}"
echo "  ── Core: remove PKMB in $d"
if [ -d "$d/deploy" ]; then (cd "$d/deploy" && docker compose --profile tls down --remove-orphans); fi
case "$(basename "$d")" in pkmb*) ;; *) echo "  x refusing to delete $d (not a pkmb folder)"; exit 1;; esac
rm -rf "$d"
echo "  ✓ PKMB removed from the core"
