<div align="center">

# Linelith · 简体中文汉化

**Unofficial Simplified Chinese localization for Linelith (Godot 3.4.4)**

![Game: Linelith](https://img.shields.io/badge/Game-Linelith-7b61ff)
![Engine: Godot 3.4.4](https://img.shields.io/badge/Engine-Godot%203.4.4-478cbf?logo=godotengine&logoColor=white)
![Language: 简体中文](https://img.shields.io/badge/Language-%E7%AE%80%E4%BD%93%E4%B8%AD%E6%96%87-e6b450)
![Verification: 34/34](https://img.shields.io/badge/Verification-34%2F34%20checks%20passed-2ea043)
![Font: SIL OFL 1.1](https://img.shields.io/badge/Font-SIL%20OFL%201.1-4c8dff)

<img src="docs/images/overview.png" alt="Linelith 简体中文汉化效果总览" width="100%">

</div>

> **非官方爱好者汉化项目。** 本仓库不包含游戏本体、原始资源包、可执行文件或 DLL；请先通过 Steam 合法拥有 Linelith。游戏原作版权归原作者所有，详见[字体与版权](#字体与版权)。

## 简介

为 Steam 版 **Linelith（Godot 3.4.4 stable）** 制作的非官方简体中文汉化。项目包含完整的中文脚本源文件、翻译对照表、已编译补丁资源、自定义重构脚本、真实导出版测试记录与全分辨率预览。

- **版本**：v1.0.0
- **目标平台**：Windows / Steam 版 Linelith（Godot 3.4.4）
- **界面字体**：站酷快乐体（ZCOOL KuaiLe），SIL OFL 1.1
- **补丁形态**：只修改/新增 5 个游戏资源，其余 140 个原始文件逐字节保持不变
- **存档兼容**：不修改原版存档与设置文件；自动测试使用隔离用户目录，个人原版存档哈希前后一致

## 汉化范围

| 位置 | 已汉化内容 |
| --- | --- |
| 主菜单 / 暂停菜单 | 继续游戏、设置、制作人员、三个存档槽、进度显示、删除、退出游戏 |
| 设置页 | 全屏、垂直同步、减少视觉效果、行走速度、主音量、音乐音量、环境音量、音效音量、返回；开启/关闭、慢速/正常、百分比 |
| 删除存档 | 两段红色中文确认提示（“确定要删除吗？”/“真的确定吗？”）及对应逻辑分支 |
| 制作人员页 | 制作与音乐署名、合辑信息、测试人员标题、四个链接入口、Godot 制作说明、原版字体与中文字体署名 |
| 游戏内 | 通关进度与“恭喜通关！感谢游玩！ :)”感谢语 |

有意保持原样的内容：`Linelith` 游戏名与标题 Logo、作者/音乐人/测试者姓名、原版网址、W/A/S/D 操作键名。Steam 客户端侧的成就名称与描述位于 Steamworks 配置，不在游戏 PCK 内，因此未改动。

## 效果预览

### 主菜单、设置与制作人员

| 主菜单与存档 | 设置页 |
| :---: | :---: |
| ![带存档进度的主菜单](docs/images/01-pause-saves.png) | ![中文设置页](docs/images/02-settings-default.png) |
| **切换后的设置状态** | **制作人员与字体署名** |
| ![切换后的设置页](docs/images/03-settings-toggled.png) | ![中文制作人员页](docs/images/04-credits.png) |

<details>
<summary><strong>展开其余实测截图：删除确认与游戏内文字</strong></summary>

| 删除确认（第一段） | 删除确认（第二段） |
| :---: | :---: |
| ![第一次删除确认](docs/images/05-delete-confirm-1.png) | ![第二次删除确认](docs/images/06-delete-confirm-2.png) |
| **游戏内 WASD 提示** | **通关提示** |
| ![游戏内 WASD 提示](docs/images/07-hints.png) | ![通关感谢语与进度条](docs/images/08-complete.png) |

</details>

全部截图由**真实导出的 Linelith.exe 在 2048×1152 视口下运行汉化资源包渲染得到**，位于 [docs/images](docs/images)。

## 安装

### 方式一：使用 Release 汉化包（推荐给玩家）

1. 完全退出游戏，在 Steam 库中右键 **Linelith → 管理 → 浏览本地文件**。
2. 先备份游戏目录中的原版 `Linelith.pck`，例如改名为 `Linelith.pck.original.bak`。
3. 从本仓库的 **Releases** 页面下载汉化 ZIP，解压后得到其中的 `Linelith.pck`。
4. 把解压出的 `Linelith.pck` 复制到游戏目录，覆盖同名文件。
5. 从 Steam 启动游戏，界面即显示为简体中文。

> Releases 附件建议使用维护者本地已构建的 `Linelith_简体中文汉化包.zip`。由于它包含原版游戏资源的修改副本，因此**不提交进 Git 历史**，只作为 Release 附件发布。

### 方式二：从自己的原版 PCK 重构（无需下载整包）

需要 **Python 3.9+**（仅依赖标准库）。已安装的正版游戏 PCK 不会被修改。

```powershell
# 在仓库根目录（README.md 所在目录）执行
python tools/apply_patch.py `
  "C:\Program Files (x86)\Steam\steamapps\common\Linelith\Linelith.pck" `
  "Linelith.zh-CN.pck"
```

脚本会：

1. 严格校验原版 `Linelith.pck` 的 SHA-256 与每个条目的 MD5；
2. 将 `patch/` 中的 5 个汉化资源覆盖/写入内存中的资源表；
3. 以 Godot 3 PCK v1 格式重新打包，并校验输出哈希。

已验证的输出 SHA-256：

```text
ac9bea2a3977462342a0c9721a11c6f05daaace7f002a1fc45955ee5bad76354
```

确认成功后，关闭游戏，把生成的 `Linelith.zh-CN.pck` 改名为 `Linelith.pck` 并替换到游戏目录（替换前备份原文件）。如果原版是其他游戏版本，脚本默认会拒绝执行；如确认兼容，可使用 `--allow-unverified-input`，但输出哈希会与已验证版本不同。

### 还原原版 / Steam 校验后

- **还原**：把备份的原版 `Linelith.pck` 覆盖回游戏目录。
- **Steam 校验后重新汉化**：把 Release 压缩包中的 `Linelith.pck` 重新覆盖到游戏目录；或再次运行上面的重构脚本。
- **Steam 更新或“验证游戏文件完整性”** 会把资源包恢复为原版，这是 Steam 的行为，与存档无关。本补丁针对 3.4.4 资源包制作，游戏大版本更新后需重新验证兼容性。

## 验证结果

本项目在**真实导出的 `Linelith.exe` 隔离副本**中加载最终汉化资源，运行了 34 项自动断言，结果：

```text
QA_RESULT passed=34 failed=0
```

已验证的典型项目：

- 132 个关卡数据正常载入，游戏启动后进入中文菜单；初始选项为“设置 / 制作人员 / 存档 1 - 空 / 存档 2 - 空 / 存档 3 - 空 / 退出游戏”。
- 通过引擎鼠标/按键输入事件实际驱动：点击“设置”进入设置页、点击“制作人员”进入制作人员页、点击“返回”返回主菜单。
- 点击“行走速度”可切换并恢复慢速；点击主音量 `+` / `-` 可调整并恢复音量。
- 8 个 2048×1152 界面状态逐张检查并留档：中文字体无缺字、制作人员三列姓名无重叠、长文本与按钮均在画布内，两级删除确认显示为红色。
- 最终运行日志没有 `SCRIPT ERROR` 或 `Parse Error`；个人原版 `save1.txt`、`prefs.txt` 的 SHA-256 在测试前后不变。

完整自动验证记录见 [docs/verification.txt](docs/verification.txt)。

**验证边界**：未自动通关全部 132 个谜题，也未以实体鼠标手动逐页点击；交互测试由 Godot 引擎输入事件在真实导出版中完成。Steam 客户端侧成就与游戏外平台功能不在验证范围内。

## 仓库结构

```text
.
├── README.md                    # GitHub 项目主页（本文件）
├── CHANGELOG.md                 # 版本记录
├── manifest.json                # 版本、资源清单、输入/输出 PCK 哈希
├── docs/
│   ├── verification.txt         # 真实导出版 34 项自动验证原文
│   └── images/                  # 9 张实测截图（含总览）
├── source/                      # 可读、可继续修订的翻译源文件
│   ├── menu.gd                  # 菜单脚本（UTF-8，Godot 3 GDScript）
│   ├── world.gd                 # 世界/通关提示脚本
│   ├── translation_map.json     # 中英文对照与 UI 状态词
│   └── main_font_dynamicfont.tres
├── patch/                       # 可直接参与 PCK 重构的编译产物
│   ├── code/menu.gdc
│   ├── code/world.gdc
│   └── font/
│       ├── ZCOOLKuaiLe-Regular.ttf
│       ├── main_font_dynamicfont.tres
│       └── OFL-ZCOOLKuaiLe.txt
├── licenses/
│   └── OFL-ZCOOLKuaiLe.txt      # SIL Open Font License 1.1 全文
└── tools/
    └── apply_patch.py           # 校验原版 PCK 并生成汉化 PCK
```

`patch/` 只包含汉化覆盖文件，不包含完整游戏资源包。`*.pck`、`*.zip`、`*.exe`、`*.dll` 已在 `.gitignore` 中排除，防止误传游戏本体或发布附件。

## 实现说明

游戏使用 Godot 3 PCK v1 归档与编译后的 GDScript 字节码（`.gdc`）。制作过程：

1. 解包 PCK 并用 GDRE Tools 精确反编译 `menu.gdc`、`world.gdc`；原始脚本反编译后再编译可逐字节还原，确认了反编译精度。
2. 对 UTF-8 中文文案、选项比较分支、设置状态词、冒号与字体引用做最小修改；新增 `latin_font`，让拉丁人名与 WASD 继续使用原版 Bombardier，而中文使用站酷快乐体。
3. 用目标字节码版本（Godot 3.4.4）重新编译为 `.gdc`，同时更新 `main_font_dynamicfont.tres` 并加入字体文件与 OFL 授权。
4. 按 Godot 3 PCK v1 格式排序、16 字节对齐、写入 MD5 并生成新包；[tools/apply_patch.py](tools/apply_patch.py) 已验证能从原版 PCK 重建出与已安装汉化包**逐字节一致**的文件。

实际资源变更：

| 资源路径 | 状态 | 说明 |
| --- | --- | --- |
| `res://code/menu.gdc` | 修改 | 中文菜单、设置值、删除确认、制作人员页与字体保留逻辑 |
| `res://code/world.gdc` | 修改 | 中文通关感谢语、加载站酷快乐体、拉丁字体 WASD |
| `res://font/main_font_dynamicfont.tres` | 修改 | `font_data` 改为新的中文字体 |
| `res://font/ZCOOLKuaiLe-Regular.ttf` | 新增 | 开源中文 UI 字体 |
| `res://font/OFL-ZCOOLKuaiLe.txt` | 新增 | 字体授权文本 |

`source/` 用于阅读、维护和翻译复用；直接安装请使用 Release，不要直接把未编译的 `.gd` 文件塞进 PCK。继续修订源码时可使用 GDRE Tools v2.7.4 的 GDScript 编译器，以 `3.4.4` 字节码版本重新编译 `menu.gd` / `world.gd`，将得到的 `.gdc` 放入 `patch/code/` 后重新运行构建脚本并更新 `manifest.json` 的预期哈希。

## 字体与版权

- **Linelith** 原作：Patrick Traynor；声音设计与音乐：Brendan Julian。游戏名称、原作代码、图像、音乐、Logo、角色、关卡与相关商标归其各自权利人所有。
- 本仓库为**非官方、非商业的爱好者本地化项目**，与原作作者、Steam 或 Godot 官方无关联，也不代表其认可。
- 站酷快乐体（ZCOOL KuaiLe）由 ZCOOL KuaiLe Project Authors 提供，按 **SIL Open Font License 1.1** 发布。字体文件与完整授权文本位于 [patch/font/ZCOOLKuaiLe-Regular.ttf](patch/font/ZCOOLKuaiLe-Regular.ttf) 与 [licenses/OFL-ZCOOLKuaiLe.txt](licenses/OFL-ZCOOLKuaiLe.txt)。
- 原版字体 **Bombardier**（Apostrophic Laboratories）仍保留在玩家原版 PCK 中并继续用于拉丁姓名与 WASD；本仓库不再分发原版字体文件。
- 截图仅用于展示汉化效果，其中游戏画面与原作素材的相关权利属于原作者。若权利人认为本仓库内容不妥，请通过 Issues 联系，我们会及时调整或移除相关内容。
- 除字体适用 OFL 外，本仓库不对原版游戏代码或素材重新授权；下载、安装补丁不会改变你合法拥有游戏副本的许可条款。

## 致谢

感谢 **Patrick Traynor** 创作 Linelith，感谢 **Brendan Julian** 的声音设计与音乐，也感谢原版制作人员页列出的各位测试者。我们保留了他们的全部姓名与原始署名链接，并为原版字体补上准确署名。

---

<details>
<summary><strong>English summary</strong></summary>

An unofficial, non-commercial Simplified Chinese fan localization for **Linelith** (Steam, Godot 3.4.4). This repository contains the localized GDScript sources, translation map, compiled overlay resources, the open-source **ZCOOL KuaiLe** font, a reproducible PCK overlay builder and verification evidence — **not** the original game or a complete PCK.

- **Apply**: download the release archive, back up the original `Linelith.pck`, replace it with the localized one, and launch through Steam.
- **Rebuild from your own copy**: `python tools/apply_patch.py <original.pck> <output.pck>` (Python 3.9+, standard library only). The verified output SHA-256 is recorded in [manifest.json](manifest.json).
- **Verified**: 34/34 checks passed inside the real exported executable with isolated user data; screenshots are in [docs/images](docs/images).
- **Credits**: Linelith by Patrick Traynor; sound design and music by Brendan Julian. ZCOOL KuaiLe is licensed under SIL OFL 1.1. All original credits remain in the game and all rights stay with their respective owners.

If the rights holders would like any content adjusted or removed, please open an issue.

</details>
