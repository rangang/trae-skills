# trae-skills

一组可复用的 [Trae](https://www.trae.ai) 智能体技能集合。每个技能都是独立目录，包含 `SKILL.md`、确定性的脚本和可审计的配置。

## 技能列表

| 技能 | 平台 | 说明 |
|---|---|---|
| [disk-cleanup](disk-cleanup/) | Windows、macOS | 扫描磁盘垃圾与缓存，按风险分级报告，确认后才清理。 |

## disk-cleanup

一个安全优先的磁盘清理技能：先扫描、后清理，未经确认绝不删除。

### 特点

- **跨平台可移植** —— 路径全部使用环境变量（Windows 用 `%TEMP%`，macOS 用 `~` 与 `$TMPDIR`）并支持 `*` 通配，不硬编码用户名。
- **默认安全** —— 扫描为只读；清理默认 dry-run，只有传 `-Execute` / `--execute` 才真正删除；内置保护路径。
- **可审计** —— 每个清理目标都写在 JSON 配置里并标注风险等级，可随时审阅和增删。
- **无额外依赖** —— Windows 用原生 PowerShell，macOS 用 Bash，不依赖第三方库。

### 风险分级

| 等级 | 含义 | 示例 |
|---|---|---|
| `safe` | 纯垃圾，可直接删除 | 临时目录、崩溃转储、缩略图缓存、Windows 更新下载、日志 |
| `appcache` | 使用时会自动重建，可能需要重新登录或重新下载 | 浏览器缓存、IDE 索引与日志、聊天软件缓存、npm/Maven/Gradle/NuGet/Cargo 缓存、Xcode DerivedData |
| `confirm` | 用户数据，必须明确确认 | 回收站/废纸篓、下载的安装包、iOS 备份 |

### 快速开始（Windows）

```powershell
# 1) 只读扫描（生成 disk-report.json）
powershell -ExecutionPolicy Bypass -File .\disk-cleanup\scripts\scan.ps1 -IncludeLargeFiles

# 2) 对确认的类别做 dry-run（不会删除任何文件）
powershell -ExecutionPolicy Bypass -File .\disk-cleanup\scripts\clean.ps1 -Categories safe,appcache

# 3) 审阅后执行
powershell -ExecutionPolicy Bypass -File .\disk-cleanup\scripts\clean.ps1 -Categories safe,appcache -Execute
```

### 快速开始（macOS）

```bash
# 1) 只读扫描
bash disk-cleanup/scripts/macos/scan.sh --include-large-files

# 2) dry-run
bash disk-cleanup/scripts/macos/clean.sh --categories safe,appcache

# 3) 审阅后执行
bash disk-cleanup/scripts/macos/clean.sh --categories safe,appcache --execute
```

> macOS 上 `rm` 是永久删除（没有回收站），且 `/Library`、`/private` 等系统路径可能需要 `sudo`。脚本不会自动提权，遇到权限不足会如实报告。

### 不会触碰的内容

用户文档与照片、聊天记录存储（如 `xwechat_files`）、已安装程序、SDK/工具链（`.dotnet`、`.rustup`）、IDE 扩展目录、`.git`、SSH 密钥，以及浏览器的站点数据与登录信息。

完整策略见 [disk-cleanup/references/safety-policy.md](disk-cleanup/references/safety-policy.md)；各类缓存位置见 [cache-catalog.md](disk-cleanup/references/cache-catalog.md) / [cache-catalog-macos.md](disk-cleanup/references/cache-catalog-macos.md)。

## 安装为 Trae 技能

把 `disk-cleanup` 目录复制到技能目录：

- **全局（Trae CN）**：`~/.trae-cn/skills/disk-cleanup/`
- **项目级**：`<工作区>/.trae/skills/disk-cleanup/`

之后对 Trae 说“清理磁盘 / 清理缓存”，技能会被自动选中。

## 目录结构

```
trae-skills/
└─ disk-cleanup/
   ├─ SKILL.md
   ├─ LICENSE
   ├─ assets/
   │  ├─ default-paths.json          # Windows 清理目标
   │  └─ default-paths-macos.json    # macOS 清理目标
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

## 许可

MIT，详见 [disk-cleanup/LICENSE](disk-cleanup/LICENSE)。
