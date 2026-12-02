# trae-skills

A small collection of reusable [Trae](https://www.trae.ai) agent skills. Each skill is a self-contained folder with a `SKILL.md`, deterministic scripts, and an auditable config.

## Skills

| Skill | Platform | Description |
|---|---|---|
| [disk-cleanup](disk-cleanup/) | Windows, macOS | Scan disks for junk and caches, report by risk, and clean only after confirmation. |

## disk-cleanup

A safety-first disk cleanup skill. It scans first and never deletes without explicit confirmation.

**Highlights**

- **Portable** — paths use environment variables (`%TEMP%` on Windows, `~` / `$TMPDIR` on macOS) and `*` wildcards. No hard-coded usernames.
- **Safe by design** — scan is read-only; cleanup runs in dry-run mode unless `-Execute` / `--execute` is passed; protected paths are refused.
- **Auditable** — every cleanup target lives in a JSON config with a risk tier, so you can review and edit what gets touched.
- **Deterministic** — plain PowerShell (Windows) and Bash (macOS) scripts, no external dependencies.

### Risk tiers

| Tier | Meaning | Examples |
|---|---|---|
| `safe` | Pure junk. Delete freely. | Temp folders, crash dumps, thumbnail cache, Windows Update downloads, logs |
| `appcache` | Regenerates on use. May need re-login or re-download. | Browser caches, IDE index/logs, chat app caches, npm/Maven/Gradle/NuGet/Cargo caches, Xcode DerivedData |
| `confirm` | User data. Ask explicitly. | Recycle bin / Trash, downloaded installers, iOS backups |

### Quick start — Windows

```powershell
# 1) Read-only scan (writes disk-report.json)
powershell -ExecutionPolicy Bypass -File .\disk-cleanup\scripts\scan.ps1 -IncludeLargeFiles

# 2) Dry-run for the confirmed categories (deletes nothing)
powershell -ExecutionPolicy Bypass -File .\disk-cleanup\scripts\clean.ps1 -Categories safe,appcache

# 3) Execute after review
powershell -ExecutionPolicy Bypass -File .\disk-cleanup\scripts\clean.ps1 -Categories safe,appcache -Execute
```

### Quick start — macOS

```bash
# 1) Read-only scan
bash disk-cleanup/scripts/macos/scan.sh --include-large-files

# 2) Dry-run
bash disk-cleanup/scripts/macos/clean.sh --categories safe,appcache

# 3) Execute after review
bash disk-cleanup/scripts/macos/clean.sh --categories safe,appcache --execute
```

> On macOS `rm` is permanent (no Trash), and some system paths (`/Library`, `/private`) may need `sudo`. The scripts do not escalate and will report denied deletions.

### Never touched

User documents and photos, chat history stores (e.g. `xwechat_files`), installed apps, SDK/toolchains (`.dotnet`, `.rustup`), IDE extension folders, `.git`, SSH keys, and browser site data / logins.

See [disk-cleanup/references/safety-policy.md](disk-cleanup/references/safety-policy.md) for the full policy and [cache-catalog.md](disk-cleanup/references/cache-catalog.md) / [cache-catalog-macos.md](disk-cleanup/references/cache-catalog-macos.md) for per-app locations.

## Install as a Trae skill

Copy the `disk-cleanup` folder into your skills directory:

- **Global (Trae CN):** `~/.trae-cn/skills/disk-cleanup/`
- **Project:** `<workspace>/.trae/skills/disk-cleanup/`

Then ask Trae to "free up disk space" or "clean temp and app caches" and the skill is selected automatically.

## Repository layout

```
trae-skills/
└─ disk-cleanup/
   ├─ SKILL.md
   ├─ LICENSE
   ├─ assets/
   │  ├─ default-paths.json          # Windows targets
   │  └─ default-paths-macos.json    # macOS targets
   ├─ references/
   │  ├─ cache-catalog.md
   │  ├─ cache-catalog-macos.md
   │  └─ safety-policy.md
   └─ scripts/
      ├─ scan.ps1 / clean.ps1 / common.ps1
      └─ macos/
         ├─ scan.sh / clean.sh / common.sh
         └─ json2tsv.js
```

## 中文简介

`disk-cleanup` 是一个安全优先的磁盘清理技能：先只读扫描并按 `safe / appcache / confirm` 三级风险报告，用户确认后才清理；默认 dry-run，内置保护路径，绝不碰文档、聊天记录、SDK 与 IDE 扩展。Windows 用 PowerShell，macOS 用 Bash，路径全部用环境变量，换机器即用。

```bash
# macOS 示例
bash disk-cleanup/scripts/macos/scan.sh --include-large-files
bash disk-cleanup/scripts/macos/clean.sh --categories safe,appcache        # dry-run
bash disk-cleanup/scripts/macos/clean.sh --categories safe,appcache --execute
```

## License

MIT. See [disk-cleanup/LICENSE](disk-cleanup/LICENSE).
