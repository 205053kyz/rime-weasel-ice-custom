# Rime 小狼毫（Weasel）纯简体增强定制版

一套基于 **Rime 小狼毫（Weasel）+ 雾凇拼音（rime-ice）+ 万象简体中文语法大模型** 深度定制的 Windows 纯本地离线中文输入法方案。主打 **0 广告、0 弹窗、不联网、不改系统权限**，融合约 **350 万条纯简体中文词条** 与自研 Lua 交互/纠错/排序插件，开箱即享媲美商业输入法的整句识别与流畅手感。

---

## 核心定制特性

1. **纯净纯简体中文环境**
   - 彻底移除繁体默认方案与简繁转换滤镜，永久锁定纯简体中文，杜绝误触切繁体。
   - 彻底移除英文混输词典（`melt_eng` / `cn_en`）与英文自定义短语，中文状态下 100% 只出纯中文；按左/右 `Shift` 瞬切英文。
   - 终端窗口（`cmd`、`PowerShell`、`Windows Terminal`）自动默认英文状态。
2. **智能退格不回退已选中文（[`lua/smart_backspace.lua`](lua/smart_backspace.lua)）**
   - 解决 Rime 默认 `ExpressEditor` 在半句选词后（如打成 `你 haui`）按 `BackSpace` 会把前面已选好的中文「你」打回拼音 `nihau` 的痛点。
   - 删除后半段错误拼音时，前面已确认的中文稳如泰山；仅当后续拼音全部删空后再按退格，才撤回前面已选文字。
3. **模糊音错音括号注音 + 4 级智能权重排序 + 高频口语快速缩写（[`lua/fuzzy_corrector.lua`](lua/fuzzy_corrector.lua) / [`rime_ice.custom.yaml`](rime_ice.custom.yaml)）**
   - 开启平翘舌（`z/zh`、`c/ch`、`s/sh`）与前后鼻音（`an/ang`、`en/eng`、`in/ing`、`ian/iang`、`uan/uang`）模糊音，并兼容雾凇原生 200+ 易错词带声调纠正。
   - 实时对比用户输入拼音与词典标准读音，仅对打错的字用括号注音（参考微软输入法，如 `cen` ➔ `陈 (chen)`、`层 (ceng)`；`zidao` ➔ `知道 知(zhi)`），正确拼写不显示任何多余注释。
   - 基于《通用规范汉字表》25 亿语料字频区分常用规范汉字（6,419 字，完整涵盖「么/圳/虑/滤」等高频构词字）与生僻字，在同拼音覆盖长度内严格执行 **4 级黄金保序重排**：
     1. 精确拼音（含合法简拼缩写）+ 全正常常用汉字（如 `zhichi` ➔ `支持`、`sm` ➔ `什么` 稳居最前，同级内完整保留雾凇词频与万象语法模型排序）
     2. 模糊音纠错 + 全正常常用汉字（自动排在精确词之后，绝不抢占精确拼音首位）
     3. 精确拼音 + 含生僻字（自动沉底）
     4. 模糊音纠错 + 含生僻字（彻底沉底）
   - 内置 70+ 日常高频口语快速缩写置顶（如 `sm` 什么、`zm` 怎么、`wsm` 为什么、`ms` 没事、`hb` 好吧、`dyx` 等一下、`kyx` 看一下、`hh` 哈哈、`xswl` 笑死我了等），聊天快速简拼一敲即出。
4. **现代 Win11 双行外观与全套翻页交互（[`weasel.custom.yaml`](weasel.custom.yaml) / [`default.custom.yaml`](default.custom.yaml)）**
   - 自适应 Windows 浅色 / 深色模式（`win11_modern_light` / `win11_modern_dark`），每页横排显示 7 个候选词。
   - 候选框右上角带醒目可鼠标点击的 `<` `>` 翻页箭头；同时支持 `-` / `=`、`PageUp` / `PageDown`、鼠标滚轮翻页，以及翻页态下 `,` / `.` 连续翻页（首页照常输出中文逗号/句号）。

---

## 组成库与上游来源致谢

本项目站在开源社区优秀项目的肩膀上构建，**所有底层引擎、基础词库、专业扩展词典与语法大模型均来自各自官方开源仓库**（为遵守仓库体积规范与上游许可，大体积词库与 366 MB 语法模型不直接打包进 Git，而是通过 [`scripts/setup.ps1`](scripts/setup.ps1) 从以下官方源自动拉取）：

| 组成模块 | 上游项目 / 仓库 | 使用版本 | 核心作用 | 开源协议 |
| :--- | :--- | :--- | :--- | :--- |
| **输入法前端引擎** | [rime/weasel](https://github.com/rime/weasel)（小狼毫） | `v0.17.4` | Windows 端 Rime 原生 TSF 前端、Lua 插件宿主与 `octagram` 语法模型支持 | GPL-3.0 |
| **主方案与基础词库** | [iDvel/rime-ice](https://github.com/iDvel/rime-ice)（雾凇拼音） | `main` (2026-12) | 简体全拼主框架、`8105` 常用字表、`41448` 扩展大字表、`base`/`ext`/`tencent`/`others` 核心中文词库、拆字反查及基础 Lua 插件 | GPL-3.0 |
| **本地中文语法大模型** | [amzxyz/rime-wanxiang-data](https://github.com/amzxyz/rime-wanxiang-data)（原 RIME-LMDG） | `LTS` (`wanxiang-lts-zh-hans.gram`) | 366 MB 本地 N-gram 简体中文语法模型，大幅提升整句长句上下文预测准确率 | CC-BY-4.0 |
| **游戏 / 二次元补充词典** | [outloudvi/mw2fcitx](https://github.com/outloudvi/mw2fcitx)（萌娘百科词库） | `20261211` (`moegirl.dict.yaml`) | 清洗后约 12.8 万条纯中文动漫、游戏、ACG、角色名及流行梗补充词条 | CC-BY-NC-SA-3.0 / MIT |
| **全领域学术术语词典** | [felixonmars/fcitx5-pinyin-zhwiki](https://github.com/felixonmars/fcitx5-pinyin-zhwiki)（中文维基百科词库） | `0.3.1` (`zhwiki-20261018.dict.yaml`) | 清洗去噪后约 145.4 万条 2~8 字纯中文计算机、理工、医学、法律、人文等学科专有名词 | Unlicense / CC-BY-SA |

> **说明**：合并后的纯中文扩展词库（`rime_ice.extended`）总计约 **350.6 万条词条**，通过 `import_tables` 将雾凇核心词库置于前排、`moegirl` 与 `zhwiki` 统一赋低权重置于末尾，既补齐专业与二次元词汇，又不打乱日常高频词序。

---

## 仓库目录结构

```text
.
├── default.custom.yaml          # 锁定单方案 rime_ice、7 候选词、左右 Shift 切中英、翻页键位
├── weasel.custom.yaml           # Win11 浅/深色自适应双行皮肤、可点击 < > 翻页按钮、终端默认英文
├── rime_ice.custom.yaml         # 扩展词库与万象模型挂载、纯简体/纯中文管线、模糊音与处理器链
├── rime_ice.extended.dict.yaml  # 8105 + 41448 + 雾凇主词库 + 萌娘百科 + 中文维基 合并词表定义
├── custom_phrase.txt            # 纯中文口语容错短语表（已移除英文条目）
├── lua/
│   ├── smart_backspace.lua      # 自研：智能退格处理器（删后半段拼音不回退已选中文）
│   └── fuzzy_corrector.lua      # 自研：模糊音错音括号注音 + 4 级常用字/精确拼音智能排序滤镜
├── scripts/
│   └── setup.ps1                # 一键拉取上游词库/模型、清洗去噪、关联目录并静默部署脚本
├── .gitignore                   # 白名单忽略隐私用户库 (*.userdb)、编译产物与上游大文件
├── LICENSE                      # GPL-3.0 开源许可证
└── README.md                    # 项目文档与上游来源致谢
```

---

## 快速安装与复现

1. 从 [rime/weasel Releases](https://github.com/rime/weasel/releases) 安装最新版 Windows 小狼毫（如 `v0.17.4`）。
2. 将本仓库克隆到本地目标用户目录（例如 `D:\App\Rime\user_data`）：
   ```powershell
   git clone https://github.com/205053kyz/rime-weasel-ice-custom.git D:\App\Rime\user_data
   ```
3. 运行一键部署脚本，自动从上游拉取雾凇基础词库、万象语法模型、萌娘百科与中文维基词典并完成清洗与部署：
   ```powershell
   powershell -ExecutionPolicy Bypass -File D:\App\Rime\user_data\scripts\setup.ps1
   ```
4. 按 `Win + 空格` 切换至「小狼毫」即可开始使用！

---

## 常用快捷键速查

| 功能 | 快捷键 / 操作 |
| :--- | :--- |
| 切换中英文 | 左 `Shift` 或 右 `Shift` |
| 候选词翻页 | 点击候选框右上角 `<` `>`、`-` / `=`、`PageUp` / `PageDown`、鼠标滚轮、翻页态 `,` / `.` |
| 拆字反查生僻字 | `uU` + 部件拼音（如 `uUhuohuo` ➔ 炎） |
| 功能开关（标点 / Emoji / 全半角） | `F4` 或 `Ctrl + ~` |

> 已精简移除日期/时间/农历快捷缩写、`[` `]` 以词定字、`v` 符号模式及内置计算器，避免干扰正常拼音输入（需要输入特殊符号/表情可直接使用 Windows 自带 `Win + .` 面板）。

---

## 隐私与许可说明

- 本仓库已通过 `.gitignore` 严格排除个人输入习惯库（`*.userdb/`）、设备标识文件（`installation.yaml`、`user.yaml`）及日志，确保不包含任何个人打字隐私。
- 本仓库自研脚本与配置采用 **GPL-3.0** 协议开源；上游各词库与模型版权归原作者所有，遵循其各自原仓库许可证。
