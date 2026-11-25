# Work state

_Last updated: 2026-11-25_

For how to ship changes, see `DEPLOYMENT.md`. The same copy is in every EVP repo, and in `E:\fahim\Gnt`.

## Repositories

| Folder | Personal (`origin`, main) | Org (`org`, dev) | Notes |
|---|---|---|---|
| `evpitch-backend` | `fahim37/EVP-Backend` | `Evpitch-Ltd/evpitch-backend` | Same history in both |
| `evpitch-admin` | `fahim37/EVP-Dashboard` | `Evpitch-Ltd/evpitch-admin` | Same history in both |
| `evpitch-frontend` | `fahim37/EVP-Frontend` | `Evpitch-Ltd/evpitch-frontend` | Same history in both |
| `flutter_giveandtake_getx` | `fahim37/EVP-Flutter` | none | One clean snapshot of `FSDTeam-SAA/flutter_giveandtake_getx@16c364b`. The old history had injected malware in it, so it was left out on purpose. |

Backups made on 2026-11-25:
- `E:\fahim\Gnt-nested-git-backup\` holds the original `.git` folders, including the full old Flutter history (it contains the malware commits, so don't push it anywhere).
- `E:\fahim\Gnt-monorepo-git-backup\` holds the short-lived `gnt-full` monorepo `.git`.

## Production status (checked 2026-11-25)

All three web apps match exactly what's running in production, apart from `.env` files and deploy marker files.

| App | Server | Live release | Contents |
|---|---|---|---|
| api | 82.29.190.125 | `/var/www/releases/api-local-currency-20261116-d423f44` | Same as `evpitch-backend` (includes local-currency pricing) |
| admin | 82.29.190.125 | `/var/www/releases/admin-local-currency-20261116-29f4a50` | Same as `evpitch-admin` |
| client | 72.61.144.61 | `/var/www/releases/client-pricing-wording-20261105-63db2a4` | Same as `evpitch-frontend` |

None of these releases was made by `scripts/deploy.sh` yet. The first run will create the first release built from the personal repos.

## Done on 2026-11-25

- Found that the live servers had a "charge candidates in their local currency" change that the local repos didn't. Synced it into the backend, admin and frontend repos.
- Removed `Co-Authored-By: Claude` lines from the three latest org commits and force-pushed org `dev`. Only the latest commit on each branch was rewritten.
- Split the projects into four personal repos (EVP-Backend, EVP-Dashboard, EVP-Frontend, EVP-Flutter), each with `origin` (personal) and `org` (Evpitch-Ltd) remotes.
- Added `DEPLOYMENT.md`, `WORKSTATE.md`, `scripts/deploy.sh` and `scripts/push-both.sh` to each web repo.
- Removed a decoy folder from the Flutter app: `android/app/src/main/kotlin/com/pooelcentral/karlfive/public/fonts/`. It held unused Font Awesome files and a fake "Blockchain Explorer" README, in the same spot where the earlier malware hid a fake `.ttf` payload.
- Stored a read-only fine-grained PAT (expires 2026-12-25) on both servers in `~/.git-credentials`, and cloned the repos there.

## Open items / follow-ups

- **Security:** the SSH password for `developer` and the PAT were pasted into a chat session. Rotate the password, or turn off SSH password login since key login works. Regenerate the PAT when convenient, and in any case before 2026-12-25.
- `EVPITCH-SECURITY-REVIEW.md` (2026-11-16, in `E:\fahim\Gnt`) lists dependency vulnerabilities (critical ones in next, next-auth, jspdf, mongoose and others). It also flags unauthenticated Socket.IO room joins in the backend and unsanitised `dangerouslySetInnerHTML` in the admin app. None of these are fixed yet.
- The server folders `/home/developer/{api,admin,client,*-stage-*}` and `~/gnt-full` are stale and aren't live. They're candidates for cleanup.
- Old release folders in `/var/www/releases` can't simply be deleted. Some current releases symlink `node_modules` and `uploads` into them.
- The Flutter app isn't deployed from here. Builds and store releases are handled separately.
