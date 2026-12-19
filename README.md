<div align="center">

# Rime 小狼毫 · 纯简体增强定制版

基于 **Weasel + 雾凇拼音 + 万象中文语法大模型** 深度定制的 Windows 本地离线输入法方案

![Platform](https://img.shields.io/badge/Platform-Windows-0078D6?style=flat-square)
![Weasel](https://img.shields.io/badge/Weasel-v0.17.4-2563EB?style=flat-square)
![Entries](https://img.shields.io/badge/词条规模-350万+-10B981?style=flat-square)
![Offline](https://img.shields.io/badge/运行模式-100%25%20离线无广告-F59E0B?style=flat-square)
![License](https://img.shields.io/badge/License-GPL--3.0-6B7280?style=flat-square)

</div>

---

## 核心特性

- **纯简体无干扰**：永久锁定纯简体中文，中文模式下 100% 只出中文，终端窗口自动默认英文，按左/右 `Shift` 瞬切中英。
- **智能退格（[`lua/smart_backspace.lua`](lua/smart_backspace.lua)）**：半句选词后（如 `你 haui`）按退格键仅逐字删除后半段错误拼音，前面已选中文保持不动；仅在后续拼音删空后再次按退格才撤回已选字词。
- **错音括号注音与 4 级智能排序（[`lua/fuzzy_corrector.lua`](lua/fuzzy_corrector.lua)）**：
  - 支持平翘舌（`z/zh`、`c/ch`、`s/sh`）与前后鼻音（`an/ang`、`en/eng`、`in/ing`、`ian/iang`、`uan/uang`）模糊音，并兼容雾凇 200+ 易错词带声调纠正。
  - 命中模糊音或错音时自动括号注音提示（如 `cen` → `陈 (chen)`、`zidao` → `知道 知(zhi)`），拼写正确时不显示多余注释。
  - 结合《通用规范汉字表》真实字频与万象语法模型，同词长内严格按 **精确常用 → 模糊常用 → 精确生僻 → 模糊生僻** 保序重排，常用词优先、生僻字自动沉底。
- **高频口语快速缩写**：内置 70+ 日常口语缩写置顶（如 `sm` 什么、`zm` 怎么、`wsm` 为什么、`ms` 没事、`hb` 好吧、`dyx` 等一下、`hh` 哈哈等），快速简拼一敲即出。
- **现代 Win11 双行外观**：浅/深色主题自动跟随系统，横排 7 候选词，候选框右上角带可点击的 `<` `>` 翻页箭头。

---

## 组成库与上游来源

本方案所有引擎、基础词库、专业词典及语法模型均来自各自官方开源仓库，通过 [`scripts/setup.ps1`](scripts/setup.ps1) 自动拉取并组合（总计约 **350.6 万条** 纯简体中文词条）：

<table>
  <thead>
    <tr>
      <th width="14%" align="center">模块</th>
      <th width="22%" align="center">上游仓库</th>
      <th width="15%" align="center">版本</th>
      <th width="35%" align="center">核心作用</th>
      <th width="14%" align="center">开源协议</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td align="center"><b>前端引擎</b></td>
      <td align="center"><a href="https://github.com/rime/weasel">rime/weasel</a><br/><sub>小狼毫</sub></td>
      <td align="center"><code>v0.17.4</code></td>
      <td align="center">Windows 原生 TSF 前端、Lua 宿主与 <code>octagram</code> 模型支持</td>
      <td align="center">GPL-3.0</td>
    </tr>
    <tr>
      <td align="center"><b>主方案词库</b></td>
      <td align="center"><a href="https://github.com/iDvel/rime-ice">iDvel/rime-ice</a><br/><sub>雾凇拼音</sub></td>
      <td align="center"><code>main</code><br/><sub>2026-12</sub></td>
      <td align="center">全拼框架、8105/41448 字表、基础/扩展/腾讯词库及拆字反查</td>
      <td align="center">GPL-3.0</td>
    </tr>
    <tr>
      <td align="center"><b>语法大模型</b></td>
      <td align="center"><a href="https://github.com/amzxyz/rime-wanxiang-data">amzxyz/rime-wanxiang-data</a><br/><sub>万象语法模型</sub></td>
      <td align="center"><code>LTS</code><br/><sub>zh-hans.gram</sub></td>
      <td align="center">366 MB 本地 N-gram 简体语法模型，显著提升整句长句准确率</td>
      <td align="center">CC-BY-4.0</td>
    </tr>
    <tr>
      <td align="center"><b>ACG 词典</b></td>
      <td align="center"><a href="https://github.com/outloudvi/mw2fcitx">outloudvi/mw2fcitx</a><br/><sub>萌娘百科</sub></td>
      <td align="center"><code>20261211</code></td>
      <td align="center">清洗后约 12.8 万条游戏、动漫、角色名与二次元纯中文词条</td>
      <td align="center">CC-BY-NC-SA-3.0<br/>/ MIT</td>
    </tr>
    <tr>
      <td align="center"><b>学术词典</b></td>
      <td align="center"><a href="https://github.com/felixonmars/fcitx5-pinyin-zhwiki">felixonmars/fcitx5-pinyin-zhwiki</a><br/><sub>中文维基百科</sub></td>
      <td align="center"><code>0.3.1</code><br/><sub>20261018</sub></td>
      <td align="center">清洗去噪后约 145.4 万条 2~8 字理工、医学、法律与人文专业术语</td>
      <td align="center">Unlicense /<br/>CC-BY-SA</td>
    </tr>
  </tbody>
</table>

---

## 仓库结构

```text
.
├── default.custom.yaml          # 全局方案与翻页键位
├── weasel.custom.yaml           # Win11 双行外观与配色
├── rime_ice.custom.yaml         # 核心管线、模糊音与缩写置顶
├── rime_ice.extended.dict.yaml  # 合并词库定义
├── custom_phrase.txt            # 中文口语短语表
├── lua/
│   ├── smart_backspace.lua      # 智能退格插件
│   └── fuzzy_corrector.lua      # 错音注音与智能排序插件
├── scripts/
│   └── setup.ps1                # 上游词库与模型一键部署脚本
├── .gitignore                   # 忽略隐私词库与大文件
├── LICENSE                      # GPL-3.0 协议
└── README.md                    # 项目说明
```

---

## 快速安装

1. 从 [rime/weasel Releases](https://github.com/rime/weasel/releases) 安装最新版 Windows 小狼毫。
2. 克隆本仓库到目标用户目录（示例为 `D:\App\Rime\user_data`）：
   ```powershell
   git clone https://github.com/205053kyz/rime-weasel-ice-custom.git D:\App\Rime\user_data
   ```
3. 运行一键部署脚本，自动拉取上游词库/模型、清洗去噪并完成部署：
   ```powershell
   powershell -ExecutionPolicy Bypass -File D:\App\Rime\user_data\scripts\setup.ps1
   ```
4. 按 `Win + 空格` 切换至「小狼毫」即可使用。

---

## 常用快捷键

<table>
  <thead>
    <tr>
      <th width="34%" align="center">功能</th>
      <th width="66%" align="center">快捷键 / 操作</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td align="center">切换中英文</td>
      <td align="center">左 <code>Shift</code> 或 右 <code>Shift</code></td>
    </tr>
    <tr>
      <td align="center">候选词翻页</td>
      <td align="center">点击右上角 <code>&lt;</code> <code>&gt;</code>、<code>-</code> / <code>=</code>、<code>PageUp</code> / <code>PageDown</code>、滚轮、翻页态 <code>,</code> / <code>.</code></td>
    </tr>
    <tr>
      <td align="center">拆字反查生僻字</td>
      <td align="center"><code>uU</code> + 部件拼音（如 <code>uUhuohuo</code> → 炎）</td>
    </tr>
    <tr>
      <td align="center">功能开关</td>
      <td align="center"><code>F4</code> 或 <code>Ctrl + ~</code>（中英标点 / Emoji / 全半角）</td>
    </tr>
  </tbody>
</table>

---

## 隐私与协议

- 仓库通过 `.gitignore` 严格排除个人输入库（`*.userdb/`）、设备标识与日志，不含任何个人打字隐私。
- 自研脚本与配置遵循 **GPL-3.0** 协议开源，上游各词库与模型遵循各自原仓库协议。
