#!/usr/bin/env python3
# Add (or update) this server's route in a running Caddy's config: read the
# config as JSON on stdin, write it back on stdout with
#   - a route for DOMAIN → CORE first on the HTTPS server, and
#   - a certificate Caddy gets for DOMAIN itself (same issuer as the rest).
# Each is tagged @id pkmb-…, so a second run replaces them, never doubles them.
import json, os, sys
D, CORE = os.environ['DOMAIN'], os.environ['CORE']
c = json.load(sys.stdin)
http = c.setdefault('apps', {}).setdefault('http', {}).setdefault('servers', {})
https = [s for s in http.values() if any(l.endswith(':443') or l.endswith(':' + os.environ.get('HTTPS_PORT', '443')) for l in s.get('listen', []))]
if not https: sys.exit('no HTTPS server in this Caddy')
for s in https:
    s['routes'] = [r for r in s.get('routes', []) if r.get('@id') != 'pkmb-route']
s = https[0]
s['routes'].insert(0, {'@id': 'pkmb-route', 'match': [{'host': [D]}], 'terminal': True,
                       'handle': [{'handler': 'reverse_proxy', 'upstreams': [{'dial': CORE}]}]})
tls = c['apps'].setdefault('tls', {})
pol = tls.setdefault('automation', {}).setdefault('policies', [])
issuers = next((p['issuers'] for p in pol if p.get('issuers')), None)
pol[:] = [p for p in pol if p.get('@id') != 'pkmb-tls']
mine = {'@id': 'pkmb-tls', 'subjects': [D]}
if issuers: mine['issuers'] = issuers
pol.insert(0, mine)
auto = tls.setdefault('certificates', {}).setdefault('automate', [])
if D not in auto: auto.append(D)
json.dump(c, sys.stdout)
