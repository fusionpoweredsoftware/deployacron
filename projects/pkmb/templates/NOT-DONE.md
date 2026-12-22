# Not done yet — {{project.title}}

Run {{run.id}}. Server: `{{server.user}}@{{server.host}}`, branch `{{git.branch}}`.

## 1. The address

- [ ] Point `{{domain}}` (an A record) at {{server.host}}.
{{#if tls}}- [ ] With tls `{{tls}}`: `caddy` gets the certificate on its own once DNS points here; `none` means your own proxy must send https://{{domain}} (and wss) to :{{port}}.{{/if}}

## 2. Getting on the list

- [ ] Add `{ "name": "{{name}}", "url": "wss://{{domain}}/play" }` to the `servers` file in pkmb-web. Being on it is what makes this server relay accounts and bots with the others.

## 3. Deploy key

- [ ] The server needs read access to the pkmb repo (deploy key, or set git.token).
