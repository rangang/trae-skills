# Cache and Junk Catalog (Windows)

Reference of where common junk and caches live. Paths use environment variables. Risk tiers follow the skill convention: `safe`, `appcache`, `confirm`.

## System junk (safe)

| Area | Path | Notes |
|---|---|---|
| User temp | `%TEMP%` | Clear contents, keep folder |
| Windows temp | `%WINDIR%\Temp` | May need elevation |
| Windows Update download | `%WINDIR%\SoftwareDistribution\Download` | Re-downloads if needed |
| Crash dumps | `%LOCALAPPDATA%\CrashDumps` | Safe |
| Error reporting | `%LOCALAPPDATA%\Microsoft\Windows\WER` | Safe |
| Internet cache | `%LOCALAPPDATA%\Microsoft\Windows\INetCache` | Safe |
| Thumbnail cache | `%LOCALAPPDATA%\Microsoft\Windows\Explorer\thumbcache_*.db` | Rebuilds automatically |
| JVM heap dumps | `%USERPROFILE%\*.hprof` | Large crash dumps |
| Delivery Optimization | `%WINDIR%\SoftwareDistribution\DeliveryOptimization` | Optional, may need elevation |

## Browsers (appcache)

- **Chrome** - `%LOCALAPPDATA%\Google\Chrome\User Data\<profile>\{Cache, Code Cache, GPUCache, Service Worker, ShaderCache, GrShaderCache, DawnWebGPUCache, DawnGraphiteCache}`. On-device AI models live in `OptGuideOnDeviceModel*` and `OptGuideOnDeviceClassifierModel*` and can be several GB; they may re-download.
- **Edge** - same subfolder names under `%LOCALAPPDATA%\Microsoft\Edge\User Data\<profile>`.
- **Firefox** - `%LOCALAPPDATA%\Mozilla\Firefox\Profiles\<profile>\cache2`.

Do not delete `Local Storage`, `IndexedDB`, `Extensions`, or `Login Data` - those hold site data and sessions, not throwaway cache.

## IDEs and editors (appcache)

- **JetBrains** - `%LOCALAPPDATA%\JetBrains\<product><version>\{caches, index, log, jcef_cache, compile-server, full-line}`. Index rebuilds on next open. Do not delete `plugins` or project settings under `%APPDATA%\JetBrains`.
- **VS Code** - `%APPDATA%\Code\{Cache, CachedData, GPUCache, Code Cache, logs}`. Do not delete `User`, `User\workspaceStorage`, or extensions.

## Chat and collaboration apps (appcache, some confirm)

- **Feishu / Lark** - `%APPDATA%\LarkShell\{aha, sdk_storage, CodeCache, GraphiteDawnCache}`.
- **DingTalk** - `%APPDATA%\DingTalk\{DingPanSyncUpgrade, log, Temp}`.
- **Doubao** - `%LOCALAPPDATA%\Doubao\User Data\{sandbox_runtime, sdk_storage, gecko_cache}` plus per-profile cache subfolders.
- **WeChat** - `%APPDATA%\Tencent\xwechat` and `%USERPROFILE%\Documents\xwechat_files` hold chat data. Treat as **confirm** or skip; never delete automatically.

## Package and build caches (appcache, re-downloadable)

| Tool | Path |
|---|---|
| npm | `%LOCALAPPDATA%\npm-cache`, `%APPDATA%\npm-cache` |
| pnpm | `%LOCALAPPDATA%\pnpm\store` |
| Yarn | `%LOCALAPPDATA%\Yarn\Cache` |
| pip | `%LOCALAPPDATA%\pip\Cache` |
| Maven | `%USERPROFILE%\.m2\repository` |
| Gradle | `%USERPROFILE%\.gradle\caches` |
| NuGet | `%USERPROFILE%\.nuget\packages` |
| Cargo | `%USERPROFILE%\.cargo\registry` |
| Go | `%USERPROFILE%\go\pkg\mod` |

## Electron updater leftovers (appcache)

Apps built on Electron leave downloaded installers in `%LOCALAPPDATA%\<app>-updater` or `%LOCALAPPDATA%\@<scope>-updater`. Safe to clear; they re-download on next update.

## User data (confirm)

- **Recycle bin** - all fixed drives, `$Recycle.Bin`.
- **Downloads installers** - `%USERPROFILE%\Downloads\*.{exe,msi,msix,appx,apk,dmg,pkg}`.
- **Project runtime logs** - application `.log` files under project `logs/` or `service-logs/` folders. Only delete logs, never source.
- **Large old files** - list via `scan.ps1 -IncludeLargeFiles`; ask per file.
