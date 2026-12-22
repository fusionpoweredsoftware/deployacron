#!/usr/bin/env bash
# Takes PKMB's route out of the running edge Caddy and deletes ~/pkmb-edge.
c=$(docker ps --format '{{.Names}}' | grep -m1 edge-caddy)
[ -n "$c" ] || { echo "  x no edge Caddy container found"; exit 1; }
echo "  ── Edge: remove $DOMAIN route from $c"
docker exec "$c" wget -qO- http://127.0.0.1:2019/config/ | python3 -c '
import json,os,sys
dom=os.environ["DOMAIN"]
d=json.load(sys.stdin); a=d["apps"]
for s in a["http"]["servers"].values(): s["routes"]=[r for r in s.get("routes",[]) if r.get("@id")!="pkmb-route"]
t=a.get("tls",{}); p=t.get("automation",{})
if "policies" in p: p["policies"]=[x for x in p["policies"] if x.get("@id")!="pkmb-tls"]
c=t.get("certificates",{})
if "automate" in c: c["automate"]=[h for h in c["automate"] if h!=dom]
print(json.dumps(d))' | docker exec -i "$c" sh -c 'cat >/tmp/x.json && wget -qO- --header "Content-Type: application/json" --post-file /tmp/x.json http://127.0.0.1:2019/load' || { echo "  x could not update $c"; exit 1; }
d="${REMOTE_DIR/#\~/$HOME}"; case "$(basename "$d")" in pkmb*) ;; *) echo "  x refusing to delete $d (not a pkmb folder)"; exit 1;; esac
cd ~ && rm -rf "$d"
echo "  ✓ route removed"
