# 简体中文语言包（zh-Hans）

Freefall 的界面文字以英文为源：代码里写英文，显示时按英文原句查 `app/Resources/zh-Hans.lproj/`。系统语言是简体中文时整包生效；其他语言的系统查不到表，原样显示英文，与上游行为一致。

这里放的是**译文的源文件和维护工具**。改译文请改 `parts/`，不要改生成出来的 `Localizable.strings`。

## 目录

```
parts/
  01-onboarding-core.strings         引导页
  02-agent-voice.strings             智能体、语音模型
  03-popover-companion.strings       主面板、屏幕上的小伙伴
  04-settings-history-update.strings 设置、历史、更新
  05-disclosure-brain.strings        隐私说明、大脑服务
  06-brain-messages.strings          大脑（Python 端）发回的任务结束、出错说明
  07-names.strings                   公司名称（保持原文）、格式串
  InfoPlist.strings                  系统权限弹窗里的说明
build_strings.py   把 parts 合并成语言包，并检查每一条
audit.py           找出界面上会显示、但语言包里没有的英文
probe/main.swift   121 句样本的回归测试（见下）
```

## 写法

一行一条：`"英文原句" = "中文";`。`/* … */` 是注释。

- **键必须和代码里的英文一字不差**，包括句末标点和引号种类（`“` `”` 与 `"`）。
- 带变量的句子是**句式**，键里用 `%@` 表示变量：`"Opened %@" = "打开了 %@";`。值里用 `%@`（按顺序）或 `%1$@`、`%2$@`（指定顺序），数量不能多于键里的。`%%` 表示百分号。
- **引号里的内容不翻译**：`"Typed \"%@\""` 里的变量是你输入的文字，原样显示。
- 模型写的回答、任务标题、命令行永远不经过句式匹配（引擎只匹配单行、1200 字以内，且嵌套最多三层）。
- 并列的公司名（`OpenRouter, Google and OpenAI`）会被按中文习惯重排，前提是每个名字都在表里；所以 `07-names.strings` 里有 `"Google" = "Google";` 这样的条目。
- 只改**显示**。参与逻辑判断的字符串（模式名、状态标签、同意名单里的公司名）不能翻译，代码里它们不经过 `L()`。

## 日常流程

```bash
cd <仓库根目录>
python3 app/scripts/l10n-zh-Hans/build_strings.py      # 合并 + 检查 + 写入 app/Resources/zh-Hans.lproj
python3 app/scripts/l10n-zh-Hans/audit.py              # 源码里显示但表里没有的英文
make app                                              # 重新打包，语言包会复制进 app/build/Freefall.app
```

`build_strings.py --check` 只检查不写入，表与 parts 不一致时退出码为 1，可以用在 CI 里。

### 运行时找漏翻

设置环境变量 `FREEFALL_L10N_LOG` 为一个文件路径，App 会把每一句“表里没有、原样显示”的文字写进去（任务标题和模型回答也会记录，忽略即可）：

```bash
FREEFALL_L10N_LOG=/tmp/miss.txt app/build/Freefall.app/Contents/MacOS/Freefall --shot settings-voice
FREEFALL_L10N_LOG=/tmp/miss.txt app/build/Freefall.app/Contents/MacOS/Freefall --render-onboarding /tmp/ob
sort -u /tmp/miss.txt
```

`--shot` 可以是 `popover`、`disclosure`、`history`、`settings`、`settings-voice`、`settings-models`、`settings-safety`、`settings-shortcuts`、`settings-privacy`、`settings-about`。

### 回归测试

`probe/main.swift` 里有 121 句样本：前 100 多句应当被翻译，最后几句（你的话、命令行、模型回答）必须原样保留。它和 `Localized.swift` 一起编译成一个极简 App：

```bash
cd "$(mktemp -d)" && mkdir -p probe.app/Contents/MacOS probe.app/Contents/Resources
cp -R <仓库>/app/Resources/zh-Hans.lproj probe.app/Contents/Resources/
swiftc -O <仓库>/app/scripts/l10n-zh-Hans/probe/main.swift <仓库>/app/Sources/FreefallCore/Localized.swift \
       -o probe.app/Contents/MacOS/probe
./probe.app/Contents/MacOS/probe      # 期望最后一行: 121/121 as expected, 0 failed
```

## 上游更新之后

1. 合并上游，重新 `make app`。
2. 跑 `audit.py` 和上面的运行时日志，新出现的英文句子就是还没翻的。
3. 在对应的 part 里补上，`build_strings.py`，再跑一遍 probe。

新增的英文在没翻之前会原样显示，不影响功能。

## 已知的不翻译

- `Freefall`、`Live`、公司名、模型名（Parakeet v3、Whisper Small…）保留原文。
- 画图标记里的字母 `F`。
- 面向 VoiceOver 的少数几句英文提示。
- 大脑（Python 端）写进日志的技术说明；其中会显示在界面上的固定句子在 `06-brain-messages.strings`。
