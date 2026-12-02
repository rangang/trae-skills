# Safety Policy

This skill deletes data, so it follows a strict, conservative policy.

## Protected paths (never auto-delete)

The scripts refuse to clear these roots even if a config mistakenly points at them:

- `%USERPROFILE%`
- `%SystemRoot%` (e.g. `C:\Windows`)
- `%LOCALAPPDATA%`, `%APPDATA%`
- `%USERPROFILE%\Documents`, `%USERPROFILE%\Desktop`, `%USERPROFILE%\Downloads`
- Any drive root such as `C:\`
- Any target marked `risk: never`

## Never delete

- User documents, photos, desktop files
- Chat history stores such as `%USERPROFILE%\Documents\xwechat_files`
- Installed applications under `Program Files`
- SDK and toolchain installs: `.dotnet`, `.rustup\toolchains`, JDKs, Android SDK
- IDE extension folders: `.vscode\extensions`, `.cursor\extensions`, `.trae\extensions`, etc.
- Version control data (`.git`), SSH keys, credentials, `.env` files
- Browser site data: `Local Storage`, `IndexedDB`, `Login Data`, cookies (clearing them logs the user out)

## Deletion rules

1. Scan is read-only.
2. `clean.ps1` runs in dry-run mode unless `-Execute` is supplied.
3. It refuses to run with no `-Categories` or `-Targets`.
4. `confirm` risk items require the user to explicitly approve them; do not bundle them into a `safe` run without asking.
5. Locked or in-use files are skipped silently. Never force-kill apps to free a file.
6. Report the before/after free space. If a deletion is denied due to permissions, report it rather than escalating silently.

## Recommended user messaging

Before executing, tell the user:

- Which categories will be cleaned and their total size
- Which items may need re-login or re-download (browser and chat `appcache`)
- That `confirm` items are irreversible (recycle bin, installers)

After executing, report the freed space per drive and any items that were skipped.
