# macOS Cache and Junk Catalog

Reference for macOS cleanup. Paths use `~` and `$TMPDIR`. Risk tiers follow the skill convention: `safe`, `appcache`, `confirm`. Deleting with `rm` on macOS is permanent (no recycle bin), so always scan and confirm first.

## System junk (safe)

| Area | Path | Notes |
|---|---|---|
| Per-user temp | `$TMPDIR` | Clear contents |
| System temp | `/private/tmp`, `/private/var/tmp` | May need sudo |
| User logs | `~/Library/Logs` | Safe |
| Diagnostic reports | `~/Library/Logs/DiagnosticReports` | Crash dumps |
| System logs | `/Library/Logs` | May need sudo |

## Caches (appcache)

| Area | Path | Notes |
|---|---|---|
| All user caches | `~/Library/Caches` | Browsers, Homebrew, pip, app caches; regenerates |
| System caches | `/Library/Caches` | May need sudo |
| Xcode DerivedData | `~/Library/Developer/Xcode/DerivedData` | Rebuilds on next build |
| Xcode device support | `~/Library/Developer/Xcode/iOS DeviceSupport` | Regenerates when device connects |
| Xcode archives | `~/Library/Developer/Xcode/Archives` | Build archives; re-export needed if deleted |
| Simulator caches | `~/Library/Developer/CoreSimulator/Caches` | Safe |
| npm | `~/.npm/_cacache` | Re-downloads |
| pnpm | `~/Library/pnpm/store` | Re-downloads |
| Gradle | `~/.gradle/caches` | Re-downloads |
| Maven | `~/.m2/repository` | Re-downloads |
| Cargo | `~/.cargo/registry` | Re-downloads |
| Go | `~/go/pkg/mod` | Re-downloads |

Do not delete `~/Library/Application Support` app data, `~/Library/Preferences`, `~/Library/Keychains`, Mail stores, or Time Machine local snapshots.

## User data (confirm)

| Area | Path | Notes |
|---|---|---|
| Trash | `~/.Trash` and `/Volumes/*/.Trashes` | Permanent after empty |
| Downloads installers | `~/Downloads/*.{dmg,pkg}` | Installer packages |
| iOS backups | `~/Library/Application Support/MobileSync/Backup` | Local device backups; large and important |

## Not handled by this skill

- Time Machine local snapshots — manage with `tmutil listlocalsnapshots /` and `tmutil deletelocalsnapshots <date>`.
- APFS snapshots and purgeable space — the OS reclaims these; do not script-delete.
- System `sudo` targets: the scripts do not escalate. Run that target manually with `sudo` if the user approves.

## Differences from Windows

- `rm` is immediate; there is no `$Recycle.Bin`. Prefer clear user messaging and dry-run.
- System caches live under `/Library`, not `%WINDIR%`.
- Package caches live under the home directory (`~/.npm`, `~/.gradle`, `~/.cargo`, `~/go`) or `~/Library/Caches`.
