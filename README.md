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

### 示例输出

`scan.ps1` 只读扫描（路径已脱敏，实际为本机路径）：

```
==== Disk usage ====
Name  UsedGB  FreeGB  TotalGB
C     169.25  30.15   199.40
D     138.36  138.26  276.63

==== SAFE (pure junk)  total 2.27 GB ====
Name                   SizeMB  Paths
UserTemp                 2289  %LOCALAPPDATA%\Temp
WindowsUpdateDownload    30.9  C:\Windows\SoftwareDistribution\Download
ThumbnailCache            5.0  %LOCALAPPDATA%\Microsoft\Windows\Explorer

==== APP CACHE (regenerates)  total 1.40 GB ====
Name             SizeMB
DoubaoCache         920
MavenRepository   216.6
EdgeCache         185.1
ChromeCache         108

==== CONFIRM (user data)  total 1.25 GB ====
Name         SizeMB
RecycleBin   1275.8
```

`clean.ps1 -Categories safe,appcache` 的 dry-run，只列出候选、不删除：

```
==== disk-cleanup [DRY-RUN] ====
Targets: UserTemp, ChromeCache, EdgeCache, MavenRepository, ...

  2289.0 MB  [safe] UserTemp
   185.1 MB  [appcache] EdgeCache
   108.0 MB  [appcache] ChromeCache
   216.6 MB  [appcache] MavenRepository

TOTAL candidate: 3.67 GB
Dry-run only. Re-run with -Execute after the user confirms the categories above.
```

### 不会触碰的内容

用户文档与照片、聊天记录存储（如 `xwechat_files`）、已安装程序、SDK/工具链（`.dotnet`、`.rustup`）、IDE 扩展目录、`.git`、SSH 密钥，以及浏览器的站点数据与登录信息。

完整策略见 [disk-cleanup/references/safety-policy.md](disk-cleanup/references/safety-policy.md)；各类缓存位置见 [cache-catalog.md](disk-cleanup/references/cache-catalog.md) / [cache-catalog-macos.md](disk-cleanup/references/cache-catalog-macos.md)。

## 安装为 Trae 技能

把 `disk-cleanup` 目录复制到技能目录：

- **全局（Trae CN）**：`~/.trae-cn/skills/disk-cleanup/`
- **项目级**：`<工作区>/.trae/skills/disk-cleanup/`

之后对 Trae 说“清理磁盘 / 清理缓存”，技能会被自动选中。

## 使用方法

### 1. 在 Trae 里用自然语言触发

技能安装后，在任意项目直接说即可，会自动选中本技能：

- “帮我扫描磁盘，看哪里占空间大”
- “清理一下 C 盘的垃圾和缓存”
- “清理临时文件和浏览器缓存”
- “磁盘快满了，帮我清理”

它会按固定流程执行：**只读扫描 → 按风险分级报告 → 询问你确认 → dry-run 预览 → 执行 → 报告释放空间**。清理前一定先征求确认。

若没有自动触发，就点名：“**用 disk-cleanup 技能清理磁盘**”。

### 2. 手动运行命令

见上方“快速开始（Windows）”和“快速开始（macOS）”。

### 3. 常用参数

| 参数（Windows / macOS） | 作用 |
|---|---|
| `-Categories safe,appcache,confirm` / `--categories` | 按风险等级选择要清理的类别 |
| `-Targets 名字` / `--targets` | 只清理指定目标（名字见配置文件） |
| `-Execute` / `--execute` | 真正执行删除；不加则为 dry-run |
| `-IncludeLargeFiles` / `--include-large-files` | 额外列出大文件 |
| `-Drives C,D`（仅 Windows） | 只扫描指定磁盘 |
| `-ConfigFile` / `--config` | 使用自定义配置文件 |

### 4. 典型流程

1. 扫描，查看分级报告与大文件
2. 决定要清理的类别（safe / appcache / confirm）
3. 先 dry-run 预览
4. 确认后加 `-Execute` / `--execute` 执行
5. 核对脚本输出的可用空间变化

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

## 常见问题（FAQ）

**Q：清理安全吗？会不会删错？**
A：扫描是只读的，清理默认 dry-run 并标注每个目标的大小与风险等级，只有你明确传 `-Execute` / `--execute` 才会真正删除。脚本内置保护路径，拒绝清理用户目录、驱动器根、系统关键目录。

**Q：会删掉我的文档或聊天记录吗？**
A：不会。用户文档、照片、聊天记录存储（如 `xwechat_files`）、已安装程序、SDK/工具链、IDE 扩展、`.git`、SSH 密钥都不在自动清理范围内。

**Q：需要管理员权限吗？**
A：用户级缓存（临时目录、浏览器/IDE/包管理器缓存）通常不需要。`Windows\SoftwareDistribution`、`/Library/Caches`、`/private/tmp` 等系统级目标可能需要管理员/sudo；脚本不会自动提权，权限不足会如实报告。

**Q：清理后需要重新登录或重新下载吗？**
A：部分 `appcache` 项会。浏览器/聊天软件的缓存清理后首次打开可能变慢或需重新登录；包管理器缓存（npm、Maven、Gradle、Cargo 等）会在下次构建时自动重新下载。

**Q：清理前能预览吗？**
A：能。`clean.ps1 -Categories ...`（不传 `-Execute`）或 `clean.sh --categories ...`（不传 `--execute`）就是 dry-run，只列出候选大小，不删除。

**Q：为什么有些文件没被删掉？**
A：正在被程序占用的文件会被自动跳过（这是保护机制）。关闭相关程序后重试即可；系统级目录则可能需要管理员权限。

**Q：支持 macOS / Linux 吗？**
A：支持 macOS（`scripts/macos/` 下的 Bash 脚本）。Linux 暂不支持。

**Q：如何自定义要清理的内容？**
A：编辑 `disk-cleanup/assets/default-paths.json`（Windows）或 `default-paths-macos.json`（macOS），增删目标并标注 `risk`；也可用 `-Targets` / `--targets` 只清理指定项。

## 许可

MIT，详见 [disk-cleanup/LICENSE](disk-cleanup/LICENSE)。
