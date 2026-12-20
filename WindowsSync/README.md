# SagaLogSync 1.0.0 for Windows

Optional Windows tray companion for bidirectional synchronization of regular
SagaLog tasks, history, completion and explicit deletions. Buff/pet/profession
cooldown reminders and UI/account settings stay local. The addon continues to
work without this tool or an internet connection. The downloadable EXE does
not require Python or a server installation.

## Setup

1. Install SagaLog 2.0.0. **Fully exit and restart WoW** after the TOC
   changes. Log in and `/reload` once to save task GUIDs and the account ID.
2. Download the SagaLogSync Windows ZIP from the
   [releases page](https://github.com/rerlache/wow-addon-SagaLog/releases),
   extract it, and run `SagaLogSync.exe`. The setup window opens on first start.
   To reopen it, right-click the SagaLogSync icon in the Windows notification
   area and choose **Status / Einrichtung**.
3. Visit [WoWAddons](https://robin.fam-handle.at/WoWAddons/) and sign up or
   sign in. Open the SagaLog page, create a connection for your WoW account,
   and request a six-digit connection code.
4. In the SagaLogSync setup window, enter the code. Leave the prefilled HTTPS
   API address unchanged when using the website above. Select the account file
   `WTF\Account\<ACCOUNT>\SavedVariables\SagaLog.lua` and that same client's
   `Interface\AddOns\SagaLog\SagaLog.toc`. The file contains `SagaLogDB` (case
   sensitive). Never select the `.bak` file. Consent to syncing the first name,
   last name, class, level, faction, race and tasks of all known characters in
   the selected account, then click **Verknuepfen und starten**. No website
   password is stored by the companion.
5. Copy the `/sagalogsync <connection GUID>` command shown in the tool's status
   window into WoW and `/reload` to persist your choice.

The program stays in the notification area. Right-click for status, immediate
sync, pause/resume or exit. Green means caught up, yellow means waiting for an
import or paused, red means an explicit error. Closing the status window does
not exit the program. There is **no automatic startup or Windows service**.
The EXE is unsigned; Windows SmartScreen may show a warning.

## Timing and safety

- The file is checked every two seconds; detected saves trigger API uploads.
  WoW normally saves on `/reload`, logout or clean exit, **not on every click**.
  The website therefore displays the last saved state, not live game memory.
- Faction and race use the saved client identifiers, such as `Alliance` and
  `Gnome`. Missing values are sent as null and do not clear known website data.
  Log in on each character and save again to populate newly added metadata.
- Web changes are polled every 30 seconds. Ordinary synchronization atomically
  replaces only `Core\SyncInbox.lua` and does not edit SavedVariables. The
  coordinated character-deletion workflow below is the sole exception.
- When web changes are ready, manually `/reload` to load the inbox. The addon
  applies it only if the expected local tasks still match. A second `/reload`
  or logout persists its receipt, after which the companion acknowledges the
  changes to the server. No keyboard simulation or memory access is used.
- Each task has a separate UUID-shaped `syncId`; quest/item `id` remains
  untouched. Existing tasks migrate automatically. Copies get independent IDs;
  archive/restore retain identity. IDs are identifiers, not security tokens.
- Explicit task removals use tombstones. Automatic history retention is **not**
  interpreted as a server deletion. Sync tombstones/cursors are not pruned by
  time, preventing old imports from recreating deleted tasks.
- Local edits made after an inbox was prepared reject the whole batch. Save the
  rejection with another `/reload` or logout; the next cycle reconciles again.
- Concurrent web/addon edits or deletion conflicts pause sync and are resolved
  on the website. The device reads the immutable resolution and safely drains
  the paginated change stream before resuming uploads.
- Web-requested character deletion is coordinated with every active device.
  The companion checks for the request before registration or task uploads,
  resolves only an exact GUID/legacy-key match, imports and acknowledges earlier
  task changes, and refuses to prepare while local task edits are unsent. After
  every device has prepared and the server marks deletion as applying, the
  companion waits until the matching WoW client is closed, rechecks that the
  character has not changed, writes a non-overwriting backup beside
  `SagaLog.lua`, removes that character and its tasks, then confirms durable
  persistence. Keep the `.character-deletion-<id>.bak` file until you have
  verified the deletion. If the character changed after preparation or its
  identity cannot be verified, synchronization stops without deleting it.
- A persistent SQLite queue retains requests, baselines and inboxes across
  restarts, offline periods and lost HTTP responses. If an addon update replaces
  the inbox, the pending batch is restored. Never delete this queue to fix an
  error or reuse one device from another installation.
- Account and connection IDs are checked by both addon and companion. One
  account database is bound to one connection; reconnecting it to a different
  connection or recovering a lost queue needs an explicit recovery/migration
  procedure, not a blind resync. Keep the companion data directory backed up.
- Device tokens use current-user Windows DPAPI. Config, queue and rotating logs
  live in `%LOCALAPPDATA%\SagaLogSync`. Queue contents include your task data;
  DPAPI protects the token, not the queue. Do not share that directory.

To disable: `/sagalogsync off`, `/reload`, then quit the tool. Revoke the device
on the website when no longer needed. Re-enabling the same connection uses the
same command shown by the tool. No other WoW-account directory is selected
automatically, and unknown rulesets are never inferred from old realm data.

## Run and build from source (developers)

Python 3.12 on Windows:

```powershell
Set-Location WindowsSync
py -3.12 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements-build.txt
.\.venv\Scripts\python.exe -m unittest discover -s tests -v
.\.venv\Scripts\python.exe app.py --check
.\.venv\Scripts\python.exe app.py
```

Build the standalone, windowless executable with the provided PowerShell script.
It uses `WindowsSync\.venv`, or the repository-root `.venv` if present, and
runs the packaged runtime check. Close SagaLogSync before replacing its EXE.
The script does not install dependencies; use the setup commands above first.

```powershell
.\build.ps1
```

Optionally supply another interpreter or output directory using
`-PythonPath` and `-OutputDirectory`. The script uses the same PyInstaller
options as CI.

`SagaLog.ico` is generated from the adjacent `SagaLog.jpg` at 16, 32, 48, 64,
128 and 256 pixels for the native window and executable icons. The tray uses the
JPEG with a colored status badge.

The EXE is `dist\SagaLogSync.exe`. The Windows workflow runs on pushes to `main`
and pull requests **only** when `WindowsSync/**` or its own workflow changes.
It tests, builds, smoke-tests and uploads a separate `SagaLogSync-Windows`
artifact, never the addon ZIP. Dependency versions and build commands are
specified; builds are not claimed to be byte-for-byte identical.

## Validation boundary

Automated parser/queue/API-adapter tests use a fake API, not the production
server. Addon import tests run with stubbed WoW APIs. The packaged `--check`
tests dependency and bundled icon loading plus a Windows DPAPI roundtrip without starting a tray
or touching a WoW account.

**A real Forever-client reload/import and deployed-API end-to-end test is still
required.** The reload behaviour of an already declared external Lua inbox has
not been established by the automated tests. If the client caches it, do not
rely on `/reload`: fully exit/start WoW for import, then log out to persist the
receipt. Check the client's rules for external companion programs.

Use disposable tasks and two characters on a test account. Check imports,
Unicode/quotes, completion/archive/restore, deletions, concurrent edit/delete
conflicts, same-name characters with different GUIDs, offline/restart and
revoked tokens. After a successful import and a later save, confirm the
website state and verify no duplicate tasks after repeating the reload.
