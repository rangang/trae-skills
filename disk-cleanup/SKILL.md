---
name: disk-cleanup
description: 清理 Windows/macOS 磁盘垃圾与缓存，按风险分级报告，确认后才删除。Use when asked to free disk space or clean temp and app caches. Do not use for deleting user documents.
license: MIT
---

# 磁盘清理（Windows 与 macOS）

面向 Windows 和 macOS 的安全优先磁盘扫描与清理。**先扫描、后清理**：只做只读扫描，只有在用户明确确认类别之后才删除。扫描过程不删除任何文件。

## 核心规则

1. **确认前绝不删除。** 先扫描，按风险等级展示各项大小，再询问用户要清理哪些类别。
2. **遵守风险分级。** `safe` = 纯垃圾；`appcache` = 会自动重建，但可能需要重新登录或重新下载；`confirm` = 用户数据，必须单独确认。
3. **绝不触碰** 用户文档/桌面、聊天记录存储（如 `xwechat_files`）、已安装程序、SDK/工具链（`.dotnet`、`.rustup\toolchains`）、IDE 扩展目录、`.git`、SSH 密钥。
4. **默认 dry-run。** `clean.ps1` 只有传 `-Execute` 才真正删除；macOS 的 `clean.sh` 只有传 `--execute` 才删除。
5. 被运行中程序占用的文件会自动跳过，这是正常现象。

## 技能包含的文件

- `scripts/scan.ps1` / `scripts/clean.ps1` / `scripts/common.ps1` —— Windows 扫描与受保护的清理
- `assets/default-paths.json` —— Windows 清理目标清单，可编辑
- `scripts/macos/scan.sh` / `clean.sh` / `common.sh` / `json2tsv.js` —— macOS 对应脚本
- `assets/default-paths-macos.json` —— macOS 清理目标清单
- `references/cache-catalog.md`、`references/safety-policy.md` —— Windows 缓存目录与安全策略
- `references/cache-catalog-macos.md` —— macOS 缓存目录

配置中的路径使用环境变量（Windows 用 `%TEMP%`，macOS 用 `~` 与 `$TMPDIR`）并支持 `*` 通配符，因此跨机器、跨用户都能使用。

## 平台分流

根据当前操作系统选择对应脚本，不要混用。

| 系统 | 扫描 | 清理 | 配置 |
|---|---|---|---|
| Windows | `scripts/scan.ps1` | `scripts/clean.ps1` | `assets/default-paths.json` |
| macOS | `scripts/macos/scan.sh` | `scripts/macos/clean.sh` | `assets/default-paths-macos.json` |

Windows PowerShell 用 `$env:OS` 判断，macOS 用 `uname` / `$OSTYPE` 判断。下面是 Windows 流程，其后是 macOS 流程。

## 工作流程

### 1. 扫描

运行扫描。技能目录即包含本 `SKILL.md` 的文件夹。

```powershell
powershell -ExecutionPolicy Bypass -File "<skill-dir>\scripts\scan.ps1" -IncludeLargeFiles
```

输出包含各磁盘使用率、按风险分组的各目标大小，以及（可选）最大文件；同时在当前目录写入 `disk-report.json`。需要精确路径时读取该 JSON。

可用 `-Drives C,D` 限定只扫描指定磁盘。

### 2. 报告并确认

用用户使用的语言汇总：

- 清理前的磁盘可用空间
- `safe` 合计、`appcache` 合计、`confirm` 合计
- 占用最大的单项

然后询问要清理哪些类别/目标。有 AskUserQuestion 工具时用其提供风险等级选项。**未得到明确答复前不要继续。**

### 3. 清理

先 dry-run，展示将要删除的内容：

```powershell
powershell -ExecutionPolicy Bypass -File "<skill-dir>\scripts\clean.ps1" -Categories safe,appcache
```

用户确认后执行：

```powershell
powershell -ExecutionPolicy Bypass -File "<skill-dir>\scripts\clean.ps1" -Categories safe,appcache -Execute
```

只清理指定目标时用 `-Targets`，例如：

```powershell
powershell -ExecutionPolicy Bypass -File "<skill-dir>\scripts\clean.ps1" -Targets RecycleBin,DownloadsInstallers -Execute
```

`clean.ps1` 会打印候选大小、每个磁盘的可用空间变化，并追加写入 `disk-cleanup.log`。若既未提供 `-Categories` 也未提供 `-Targets`，脚本会拒绝运行；`never` 风险与受保护路径始终跳过。

### 4. 验证

根据脚本输出报告清理前后的可用空间。用户需要更多时，从第 1 步重复。

## macOS 流程

安全规则相同。macOS 上 `rm` 是永久删除，务必先 dry-run。

```bash
# 扫描（只读）
bash "<skill-dir>/scripts/macos/scan.sh" --include-large-files

# 对确认的类别做 dry-run
bash "<skill-dir>/scripts/macos/clean.sh" --categories safe,appcache

# 用户确认后执行
bash "<skill-dir>/scripts/macos/clean.sh" --categories safe,appcache --execute
```

只清理指定目标用 `--targets Trash,DownloadsInstallers`。系统级路径（`/Library/*`、`/private/*`）可能需要 `sudo`；脚本不会自动提权，遇到被拒绝的删除应如实报告，不要反复重试。

## 自定义清理目标

编辑 `assets/default-paths.json` 增删目标（macOS 编辑 `assets/default-paths-macos.json`）。每个条目支持：

| 字段 | 含义 |
|---|---|
| `name` | 唯一标识，供 `-Targets` / `--targets` 使用 |
| `risk` | `safe`、`appcache` 或 `confirm` |
| `type` | `dirContents`、`path`、`files` 或 `recyclebin` |
| `path` / `paths` | 单个路径或路径列表；支持环境变量与 `*` 通配 |
| `include` | `files` 类型下，一个或多个匹配模式 |
| `recurse` | `files` 类型下是否递归子目录 |

要使用自定义配置，给脚本加 `-ConfigFile <路径>`（macOS 用 `--config <路径>`）。

## 注意事项

- 部分 `appcache` 目标（浏览器、聊天软件）清理后可能需要重新登录或重新下载，执行前应告知用户。
- Windows 更新缓存与 Windows 临时目录可能需要提权才能完全清空；若删除被拒绝，如实报告，不要反复重试。
- 本技能不支持 Linux。
