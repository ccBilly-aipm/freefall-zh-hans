# Freefall 中文版（简体中文界面）

[English](README.md) · 上游：[walidboulanouar/freefall](https://github.com/walidboulanouar/freefall)

**Freefall 中文版**是开源项目 Freefall 的简体中文本地化版本：界面、引导、设置、历史、隐私说明、权限弹窗和出错提示全部是中文。它是 [OpenAI Skydive](https://openai.com/index/skydive/) 的开源替代品——一个住在菜单栏里的“语音 + 屏幕”智能体：你按住快捷键说一句话，它看着屏幕替你点击、输入、切换 App，并且随时可以被你打断。

- 系统语言是简体中文时自动显示中文；其他语言保持英文，行为与上游一致。
- 不绑定模型：DeepSeek、OpenRouter、OpenAI、Anthropic、Gemini、本机 Ollama 都可以用，也可以用你已登录的 ChatGPT 订阅（通过 Codex CLI，不需要 API 密钥）。
- 语音可以完全留在本机（Whisper，支持中文），不发给任何公司。
- MIT 许可，基于上游 v0.3.0（提交 `67d3757`）。

| 引导：选择智能体 | 主面板 |
| --- | --- |
| ![Freefall 中文版引导页：选择你的智能体](docs/images/zh-Hans/onboarding-agent.png) | ![Freefall 中文版主面板](docs/images/zh-Hans/popover.png) |

## 目录

- [安装（从源码构建）](#安装从源码构建)
- [第一次使用](#第一次使用)
- [快捷键](#快捷键)
- [中文语音怎么选](#中文语音怎么选)
- [使用国内模型和 API](#使用国内模型和-api)
- [常见问题](#常见问题)
- [与上游的关系、更新与贡献翻译](#与上游的关系更新与贡献翻译)

## 安装（从源码构建）

要求：**macOS 14 或更新的版本，Apple 芯片（M 系列）**。Intel Mac 不受支持。需要 Xcode 命令行工具和 Python 3.11+（或 [uv](https://docs.astral.sh/uv/)。

```bash
xcode-select --install            # 只需命令行工具，不需要 Xcode
git clone https://github.com/ccBilly-aipm/freefall-zh-hans && cd freefall-zh-hans
make app                          # 一条命令：Python 大脑 + Freefall.app
open app/build/Freefall.app
```

想放进「应用程序」：

```bash
ditto app/build/Freefall.app /Applications/Freefall.app && open /Applications/Freefall.app
```

说明：

- 官网的一行安装脚本和 DMG 安装的是**英文原版**。中文版目前需要从源码构建。
- `make app` 用本机的一个稳定签名身份给 App 签名，重新构建后录屏、无障碍、麦克风权限不会丢。
- 语音模型（Whisper Small 约 250 MB）在引导页或“设置 > 语音”里点“下载”即可，第一次下载需要联网。

给 AI 智能体的安装说明见 [llms.txt](llms.txt)。

## 第一次使用

启动后菜单栏出现 Freefall 的图标，引导分三步，全部中文：

1. **智能体**：选模型。可以选“已在这台 Mac 上登录”的账号、手动粘贴密钥，或者点“只想随便看看？用演示模型”先体验。
2. **权限**：逐个打开“系统与App保护覆盖”（旧系统叫“无障碍”）、“录屏与系统录音”、“麦克风”。每个按钮都会直接打开“系统设置”里对应的页面。如果 macOS 要求退出并重新打开，引导会回到这一步。
3. **语音**：选语音识别模型。**说中文请看下一节**，不要直接用默认推荐的那一个。

之后按住说话快捷键，说出要求，例如“帮我把这段改成中文”“打开备忘录新建一条笔记”“往下滚动一页”。

四种模式：

| 模式 | 它做什么 |
| --- | --- |
| 演练 | 只看和规划，什么都不动 |
| 后台 | 在你的 App 里替你操作，你可以继续干别的 |
| 操控 | 用你真实的鼠标和键盘来操作 |
| 指引 | 它指路，你来点 |

## 快捷键

| 操作 | 默认快捷键 |
| --- | --- |
| 按住说话 | `⌃Space`；如果它被“切换输入法”占用，会改用 `⌃⇧Space` |
| 打开 Freefall | `⇧⌘Space` |
| 停止一切 | 连按两次 `Esc`（固定，不能改） |
| 确认 / 取消 | `Return` / `Esc` |

![Freefall 中文版设置：快捷键](docs/images/zh-Hans/settings-shortcuts.png)

在“设置 > 快捷键”里可以改。macOS 自己已经在用的快捷键（聚焦搜索、截屏、切换 App 等）会被拒绝并说明原因。

## 中文语音怎么选

这是中文用户最需要注意的地方。Freefall 自带四个语音识别模型，**只有 Whisper 系列支持中文**：

| 模型 | 大小 | 中文 | 说明 |
| --- | --- | --- | --- |
| Whisper Small | 250 MB | ✅ | 体积最小，Apple 芯片上每句约 0.7 秒。推荐中文用户使用 |
| Whisper Turbo | 1.1 GB | ✅ | 更准确，更慢，占用更多内存 |
| Parakeet v3 | 670 MB | ❌ | 上游的默认推荐，只支持 25 种欧洲语言 |
| Canary 180M Flash | 580 MB | ❌ | 最快，支持英法德西 |
| 云端 | 无需下载 | 取决于服务商 | 见下一节 |

在“设置 > 语音 > 语音识别”里选 **Whisper Small（在这台 Mac 上）** 或 **Whisper Turbo（在这台 Mac 上）**，语言选“中文”或“自动检测”。语音在本机转成文字，不会发到任何地方；文字形式的请求仍会发给你选的模型。

![Freefall 中文版设置：语音](docs/images/zh-Hans/settings-voice.png)

**注意：ChatGPT 订阅方案下，“云端”语音识别用的是 OpenAI 的接口，需要另外保存 OpenAI API 密钥，否则按住说话会被关闭。** 用 ChatGPT 订阅又想用语音，请选本机的 Whisper。

Live 模式（连续对话，边说边做）需要 Gemini 或 OpenAI 的实时模型和对应的 API 密钥，和“语音留在本机”不能同时开启。

## 使用国内模型和 API

| 你有的 | 怎么配 |
| --- | --- |
| DeepSeek API 密钥 | 引导页选 **DeepSeek**，粘贴密钥即可。语音识别可以直接用 DeepSeek 自己的云端识别，不需要额外的密钥 |
| 其他国内模型（通义千问、GLM、Kimi 等） | 在 OpenRouter 上取一个密钥，引导页选 **OpenRouter**，模型名填 `openrouter:` 上对应的模型 ID |
| 本机模型 | 安装 [Ollama](https://ollama.com)，引导页选 **Ollama**，按提示 `ollama pull` 一个模型 |
| ChatGPT 订阅（没有 API 密钥） | 安装 Codex CLI 并 `codex login`，引导页会检测到并出现“使用 ChatGPT” |

密钥保存在 macOS 钥匙串里，只传给 Freefall 自己启动的本机大脑进程（`127.0.0.1`），不会写进文件或命令行参数。

## 常见问题

**按了麦克风没有反应 / 不能说话？**
看“设置 > 语音 > 语音识别”。如果选的是 Parakeet 或 Canary，它们听不懂中文；如果选了“云端”但没有对应服务商的密钥，按住说话会被关闭。改成 Whisper Small 即可。

**任务提示“没有捕获到画面”？**
录屏权限没开，或者无障碍权限关闭、焦点停在密码输入框上。到“系统设置 > 隐私与安全”里把 Freefall 打开；如果已经打开，用“–”移除 Freefall 再用“+”重新添加这一份，然后退出并重开。

**前台的 Electron 应用（部分编辑器、聊天工具）偶尔卡住？**
Freefall 在判断屏幕上有没有密码框时，会临时打开前台 Chromium/Electron 类应用的辅助功能开关。我们观察到个别 Electron 应用会因此卡住。如果遇到：把访达之类的非 Electron 应用放在最前面再说话，或者使用私密模式（只共享指定的一个 App）。

**权限已经给过了，为什么还要再给？**
macOS 把权限绑定在 App 的签名上。用 `make app` 构建会用本机的稳定签名身份，重新构建不会丢权限；换一台 Mac 构建或改用 ad-hoc 签名则需要重新授权。

**任务结束时的说明是中文吗？**
是。“转了 6 轮仍未完成”“任务失败：没有捕获到画面”这类说明已翻译。你自己说的话、任务标题和模型写的回答保持原样，不会被改动。

**即时命令要用英文吗？**
`scroll down`、`next tab`、`zoom in` 这类不需要模型的即时命令目前只认英文（和少量西班牙语）。配了模型以后直接说中文即可，由模型来理解。

## 与上游的关系、更新与贡献翻译

- 本仓库是 [walidboulanouar/freefall](https://github.com/walidboulanouar/freefall) 的本地化分支，功能代码与上游一致，只增加了中文语言包和显示时查找译文的 `L()` 函数。
- 译文是按“英文原句”查找的：代码里的英文不变，显示时换成中文。所以上游更新后，新增的英文句子会原样显示，不会出错，只是还没翻译。

补充或修改译文：

```bash
# 1. 编辑 app/scripts/l10n-zh-Hans/parts/*.strings（按页面分文件，一行一条）
# 2. 合并成语言包并做检查
python3 app/scripts/l10n-zh-Hans/build_strings.py
# 3. 找出界面上显示了、但语言包里没有的英文
python3 app/scripts/l10n-zh-Hans/audit.py
FREEFALL_L10N_LOG=/tmp/miss.txt /Applications/Freefall.app/Contents/MacOS/Freefall --shot settings-voice
make app
```

规则：引号里的内容（你输入的文字、模型说的话）永不翻译；只改显示，不改参与逻辑判断的字符串。详见 [app/scripts/l10n-zh-Hans/README.md](app/scripts/l10n-zh-Hans/README.md)。

## 许可

MIT，与上游相同。Copyright (c) 2026 Freefall contributors。
