# RAK REMOTE SERVER

Remote desktop client with a console-aware login, built for our own servers.

## Build
Run the "Windows only build" workflow from the Actions tab. Before the first run add three repository secrets
(Settings, Secrets and variables, Actions): `RAK_SERVER` (host of the ID/relay server), `RAK_KEY`
(the public key from `id_ed25519.pub`) and `RAK_API` (address of the console, e.g. `http://host:21114`).

## License
Licensed under the GNU Affero General Public License v3.0 (see `LICENCE`). This is a modified version of
open-source software; the source of this build must be made available to everyone who receives the app.
See `NOTICE`.
