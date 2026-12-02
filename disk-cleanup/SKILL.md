---
name: disk-cleanup
description: Scan Windows disks for junk and caches, report by risk, and clean only after confirmation. Use when asked to free disk space or clean temp and app caches. Do not use for deleting user documents.
license: MIT
---

# Disk Cleanup (Windows and macOS)

Safety-first disk scan and cleanup for Windows and macOS. Scan and report first; delete only after the user explicitly confirms the categories. Nothing is removed during a scan.

## Core rules

1. **Never delete anything before the user confirms.** Always run a scan, present sizes grouped by risk, then ask which categories to clean.
2. **Respect the risk tiers.** `safe` = pure junk. `appcache` = regenerates but may need re-login or re-download. `confirm` = user data; ask explicitly.
3. **Never touch** user Documents/Desktop, chat history store (e.g. `xwechat_files`), installed apps, SDK/toolchain installs (`.dotnet`, `.rustup\toolchains`), IDE extension folders, `.git`, or SSH keys.
4. **Dry-run by default.** `clean.ps1` deletes only when `-Execute` is passed.
5. If a file is locked by a running app it is skipped automatically; that is expected.

## Files in this skill

- `scripts/scan.ps1` / `scripts/clean.ps1` / `scripts/common.ps1` - Windows scan and guarded cleanup
- `assets/default-paths.json` - Windows target list, editable
- `scripts/macos/scan.sh` / `clean.sh` / `common.sh` / `json2tsv.js` - macOS equivalents
- `assets/default-paths-macos.json` - macOS target list
- `references/cache-catalog.md`, `references/safety-policy.md` - Windows catalog and policy
- `references/cache-catalog-macos.md` - macOS catalog

Paths in the configs use environment variables (`%TEMP%` on Windows, `~` and `$TMPDIR` on macOS) and support `*` wildcards, so the skill is portable across machines and users.

## Platform routing

Pick the script set for the current OS. Do not mix them.

| OS | Scan | Clean | Config |
|---|---|---|---|
| Windows | `scripts/scan.ps1` | `scripts/clean.ps1` | `assets/default-paths.json` |
| macOS | `scripts/macos/scan.sh` | `scripts/macos/clean.sh` | `assets/default-paths-macos.json` |

Detect with `$env:OS` on Windows PowerShell or `uname` / `$OSTYPE` on macOS. The Windows workflow below is unchanged; the macOS workflow is described after it.

## Workflow

### 1. Scan

Run the scan. Resolve the skill directory as the folder containing this `SKILL.md`.

```powershell
powershell -ExecutionPolicy Bypass -File "<skill-dir>\scripts\scan.ps1" -IncludeLargeFiles
```

This prints drive usage, per-target sizes grouped by risk, and optionally the largest files. It also writes `disk-report.json` in the current directory. Read the summary and the JSON if you need exact paths.

Optionally restrict drives with `-Drives C,D`.

### 2. Report and confirm

Summarize for the user in their language:

- Drive free space before cleanup
- `safe` total, `appcache` total, `confirm` total
- The largest individual items

Then ask which categories/targets to clean. Use the AskUserQuestion tool when available, offering the risk tiers as options. Do not proceed without an explicit answer.

### 3. Clean

Dry-run first to show exactly what would be removed:

```powershell
powershell -ExecutionPolicy Bypass -File "<skill-dir>\scripts\clean.ps1" -Categories safe,appcache
```

After the user confirms, execute:

```powershell
powershell -ExecutionPolicy Bypass -File "<skill-dir>\scripts\clean.ps1" -Categories safe,appcache -Execute
```

Clean specific targets only with `-Targets`, for example:

```powershell
powershell -ExecutionPolicy Bypass -File "<skill-dir>\scripts\clean.ps1" -Targets RecycleBin,DownloadsInstallers -Execute
```

`clean.ps1` prints candidate sizes, the free-space change per drive, and appends to `disk-cleanup.log`. It refuses to run if neither `-Categories` nor `-Targets` is given, and it always skips `never` risk and protected paths.

### 4. Verify

Report the before/after free space from the script output. If the user wants more, repeat from step 1.

## macOS workflow

Same safety rules. `rm` is permanent on macOS, so always dry-run first.

```bash
# Scan (read-only)
bash "<skill-dir>/scripts/macos/scan.sh" --include-large-files

# Dry-run for the confirmed categories
bash "<skill-dir>/scripts/macos/clean.sh" --categories safe,appcache

# Execute after the user confirms
bash "<skill-dir>/scripts/macos/clean.sh" --categories safe,appcache --execute
```

Clean specific targets with `--targets Trash,DownloadsInstallers`. System-level paths (`/Library/*`, `/private/*`) may need `sudo`; the scripts do not escalate, so report denied deletions instead of retrying.

## Customizing targets

Edit `assets/default-paths.json` to add or remove targets. Each entry supports:

| Field | Meaning |
|---|---|
| `name` | Unique id, used by `-Targets` |
| `risk` | `safe`, `appcache`, or `confirm` |
| `type` | `dirContents`, `path`, `files`, or `recyclebin` |
| `path` / `paths` | One path or a list; env vars and `*` wildcards allowed |
| `include` | For `files` type, a glob or list of globs |
| `recurse` | For `files` type, search subfolders |

To pass a custom config, add `-ConfigFile <path>` to either script.

## Notes

- Some `appcache` targets (browser and chat apps) may require re-login or re-download after cleaning. Mention this before executing.
- Windows Update and Windows Temp folders may need an elevated shell to fully clear. If deletion is denied, report it instead of retrying.
- Linux is out of scope for this skill.
