# 真机验证 Handoff：SSH 编辑与常用命令

这份文档交给在 iPhone / iPad 上验证 PR #9（预发布 `v0.1.0-beta.1`）的人。端到端测试台（docs/E2E-TESTING.md）已经在 Linux 上覆盖了 UIKit 以下的全部终端管线，479 个测试全部通过。真机要验证的是测试台够不到的部分：

- UIKit 层的编译与运行；
- 绘制本身；
- 系统键盘与输入法；
- 手势；
- 实际手感。

按下面的顺序走一遍，大约需要一个小时。每一项都写了"预期"。凡是和预期不符的地方，按第 6 节的格式记录下来。

## 1. 要测的版本

- 分支 `claude/dazzling-fermat-4096z1`（PR #9，**未合并到 main**）。
- 如果已经打了 `v0.1.0-beta.1`，就用 tag 对应的提交；否则用分支最新提交。
- 记下 `git rev-parse --short HEAD`，反馈时要带上。

## 2. 编译与单元测试（Mac）

```sh
git fetch origin claude/dazzling-fermat-4096z1
git checkout claude/dazzling-fermat-4096z1
export DEVELOPMENT_TEAM=<你的 Team ID>
xcodegen generate
open Muxi.xcodeproj
```

1. **先编译 Muxi target。** `TerminalView.swift` 和 `TerminalSession.swift` 在 Linux 上只做过语法检查，是这个 PR 里唯一没真正编译过的改动。如果编译报错，先修编译再往下走，并把报错贴回 PR。
2. **在模拟器上跑 MuxiTests**（⌘U）。重点看下面几组：

   | 测试 | 为什么要看 |
   |---|---|
   | `TerminalSessionTests` | 新增 4 个：断线不覆盖失败原因、主机输出更新括号粘贴状态、光标位置应答、光标键跟随 DECCKM |
   | `UnconfirmedRenderingTests` | 渲染器改过（反色、下划线、暗淡、斜体、隐藏光标），会走真实的 `TerminalView` 绘制 |
   | `VTParserTests`、`TerminalCellTests` | 各有一个断言随新行为调整过：1049 不再把光标移回原点；真彩色映射到最近的 256 色 |

3. **装到真机**，用 Debug 或 Release 都可以。验证手感（第 4.7 节）时请用 Release。

## 3. 测试主机

手机和 Mac 在同一个 Wi-Fi 下，在 Mac 上执行：

```sh
Scripts/device-host.sh start
```

第一次运行会构建测试台的 Docker 镜像，需要几分钟。之后会输出一段连接信息：

```text
  Host      192.168.x.x     ← Mac 的局域网地址
  Port      2222
  User      muxi
  Password  muxi-e2e
```

这台主机就是测试台用的同一个镜像，里面有 OpenSSH、vim、nano、emacs、htop、top、mc、dialog、whiptail、fzf、ncdu、git、man、python3、zsh、fish、tmux、screen、less、pv、curl 等程序。

`~/device` 目录下预置了测试文件：

| 文件 | 内容 |
|---|---|
| `notes.txt` | 40 行英文 |
| `cjk.txt` | 中文、emoji、组合字符 |
| `sample.py` | 用来看语法高亮 |
| `a.txt` / `b.txt` | 用来看 diff |
| `long.txt` | 500 行 |
| `wide.txt` | 超长行 |
| `demo.1` | 手册页 |
| `repo/` | git 仓库：31 个提交、一个合并，还有一处未提交的修改 |

zsh、fish、screen 的配置也已准备好，启动时不会弹首次运行的提问。

其他命令：
- `Scripts/device-host.sh status`：查看连接信息；
- `Scripts/device-host.sh rekey`：换一把主机密钥，用于验证第 4.1 节的警告界面；
- `Scripts/device-host.sh stop`：停掉并删除容器。

> 主机运行期间，同一网络里的任何人都能用这个账号登录。测完请执行 `stop`。

在 Muxi 里新建连接：
- 主机：Mac 的地址；端口：2222；用户：muxi；认证方式：密码。

想用自己的服务器也可以，但要注意：Ubuntu 的 PAM 会用 `/etc/default/locale` 覆盖客户端发来的 LANG。这是服务器的配置，不是 Muxi 的问题。

## 4. 验证清单

格式：**步骤** → 预期。每一项后面括号里是测试台中覆盖同一问题的测试，测试台已经通过，真机上要看的是"看起来、用起来是不是这样"。连上后先执行 `cd ~/device`。

### 4.1 连接

- [ ] **首次连接** → 连接页依次出现"TCP 已建立 → 认证完成 → Shell 已打开"，然后进入 shell。（`testConnectReportsStagesAndOpensAShell`）
- [ ] **执行 `stty size; echo $TERM; stty -a | grep -o iutf8`** → 输出的行列数和屏幕一致，`xterm-256color`，`iutf8`。（`testPTYHasTheWindowSizeTermAndEnvironment`）
- [ ] **主机密钥变更**：断开 → 在 Mac 上执行 `Scripts/device-host.sh rekey` → 重新连接 → 失败页明确写出"This host's key has changed. It was … and is now …"。**不能**是笼统的"End of file"或"已断开"。验证完在 设置 → 已知主机 里移除这条记录，再连接一次，确认能连上。（`testHostKeyIsPinnedAndAChangedKeyIsRefused`、`testTheEndOfAFailedConnectionDoesNotHideWhyItFailed`）
- [ ] **密码输错** → 失败页说明认证被拒。（`testWrongPasswordIsRefused`）
- [ ] **在 shell 里执行 `exit`** → 会话变为已断开，保留最后一屏并变灰。

### 4.2 输入

- [ ] **nano 里用软键盘回车**：`nano n.txt`，输入 `first`，按软键盘回车，再输入 `second`。→ 分成两行。修复前会触发 nano 的 Justify（重排段落）。用 Ctrl-O、回车、Ctrl-X 保存退出后，`cat n.txt` 应该显示两行。（`testSoftReturnBreaksTheLine`）
- [ ] **vim 插入模式里用工具栏方向键**：`vim notes.txt`，按 `i`，然后按工具栏的 ↓ → ↑。→ 光标正常移动，**不会**退出插入模式，也**不会**插入 A/B/C/D 字母。（`testToolbarArrowsMoveInInsertMode`）
- [ ] **cooked 模式下退格删中文**：执行 `cat > c.txt`，输入"中文"，退格一次，回车，再按工具栏 Ctrl 加 d。→ `od -An -tx1 c.txt` 输出 `e4 b8 ad 0a`，即只剩一个"中"。（`testCookedModeBackspaceErasesAWholeChineseCharacter`）
- [ ] **密码提示**：执行 `read -s -p 'Password: ' pw; echo; echo ${#pw}`，输入 `hunter2`。→ 屏幕上和回滚历史里都看不到明文，输出 7。（`testHiddenPasswordPrompt`）
- [ ] **工具栏粘滞修饰键**：先锁定 Ctrl，再按 c → 中断；锁定 Alt，再按 b → 光标后退一个单词。（`testMetaChordsFromTheToolbar`）
- [ ] **多行粘贴进 vim**：先复制下面这段：

  ```
  def f():
      if x:
          return 1
  ```

  然后执行 `vim -c 'set ai' p.py`，按 `i`，长按选择粘贴。→ 缩进与原文一致，**不会**越粘越往右缩进（括号粘贴生效）。（`testBracketedPasteInInsertMode`）
- [ ] **Tab 补全**：执行 `cat zzz` 后按 Tab（不存在的文件，会响铃）。→ 行里**没有** `�`。（`testTabCompletionBellLeavesNoMark`）
- [ ] **外接键盘（如果有）**：方向键、Home/End、F1–F12、Option 作 Meta 都正常工作。

### 4.3 编辑器

- [ ] **vim**：`vim sample.py`。语法有颜色。`:set number cursorline` 后行号和当前行高亮可见。`V` 加 `jj` 的选区**可见**（修复前反色不绘制，选区不可见）。`:set laststatus=2` 后状态栏是反色。`/greet` 搜索命中有高亮。`:vsplit` 后分隔线和两侧状态栏正确。（`VimScenarioTests`）
- [ ] **vim 里的中文**：`vim cjk.txt`，用 `l`/`h` 横穿中文和 emoji，用 `x` 删一个字，`i` 插入一个字。→ 光标始终落在字符上，删改后整行不错位。（`testChineseTextAndCursorAcrossWideCharacters`、`testEmojiLine`）
- [ ] **退出编辑器后能看回滚历史**：先 `seq 1 300`，再 `vim notes.txt` 然后 `:q`。→ shell 画面恢复原样；向上滑动能看到之前那 300 行。修复前，退出全屏程序后历史在视图里丢失。（`testAlternateScreenHidesAndRestoresHistory`）
- [ ] **Ctrl-Z 挂起**：在 vim 里改一个字，按工具栏 Ctrl 加 z → 回到 shell，显示 Stopped；执行 `fg` → vim 完整重绘；`:wq` 保存。（`testSuspendAndResumeVim`）
- [ ] **nano**：`nano notes.txt`。顶部标题栏和底部两行快捷键提示是反色。方向键、Ctrl-K 剪切、Ctrl-U 粘贴、Ctrl-W 搜索都正常。（`NanoScenarioTests`）
- [ ] **emacs**：`emacs -nw -Q notes.txt`。2 秒内出现界面，底部模式行反色。输入一行，按 C-x C-s 保存，C-x C-c 退出。（`testEmacsStartsPromptlyAndSavesOverSSH`）

### 4.4 常用命令

- [ ] **`top`** → 进程表头那条反色栏**占满整行**，包括最后一格。按 `1`、`c`、`q` 都正常。（`testTopAndItsKeys`）
- [ ] **`htop`** → CPU/内存条、颜色、选中行都正确。F5 切到树状视图，F2 打开设置页，F10 退出。（`testHtopAndItsFunctionKeys`）
- [ ] **`mc -u`** → 双面板的边框是连续的线框，不是 `lqqk` 这类字母。方向键、Tab、F10 加回车退出都正常。（`testMidnightCommander`）
- [ ] **`man -l demo.1`** → 粗体和下划线可见，中文段落正确。空格翻页，`q` 退出。（`testManPageBoldUnderlineAndScrolling`）
- [ ] **`cd repo; git log --graph --oneline --all --color`、`git diff`、`git log`** → 图形线条和颜色正确，分页器能翻页和退出。（`testGitLogGraphAndStatus`、`testGitLogInThePager`）
- [ ] **`less -S wide.txt`** → 超长行被截断，左右方向键能横向滚动。（`testLessChopsLongLinesAndScrollsSideways`）
- [ ] **`watch -n 1 date`** → 每秒原地刷新、没有残影；Ctrl-C 退出后 shell 画面恢复。（`testWatchRepaints`）
- [ ] **进度条**：执行 `head -c 3000000 /dev/zero > z; pv -L 2m z > /dev/null`。→ 进度条在同一行原地刷新，结束时停在 100%。（`testPvProgressBar`）
- [ ] **对话框**：执行 `dialog --menu 'Pick' 14 40 3 1 A 2 B 3 C`。→ 蓝色背景铺满（不只是有字的地方），边框连续，方向键和回车可用。再试一次 `whiptail --yesno 'OK?' 10 40`。（`testDialogMenu`、`testWhiptailYesNo`）
- [ ] **乱码后恢复**：执行 `head -c 4000 /dev/urandom`，屏幕会乱，然后输入 `reset` 并回车。→ 屏幕清空，后续输出正常，光标可见。（`testResetAfterBinaryGarbage`）
- [ ] **zsh 和 fish**：先执行 `zsh`，再执行 `printf 'no newline'`。→ 下一行出现反色的 `%` 标记；右侧提示符 `[0]` 对齐在屏幕右边缘。然后执行 `fish`，输入 `ech` 显示为红色，补全成 `echo` 后变色，并出现灰色的自动建议。（`testZshPromptsAndMenuCompletion`、`testFishHighlightingAndAutosuggestion`）
- [ ] **python3 交互环境**：执行 `python3`，输入表达式、多行 `def`、方向键 ↑ 调历史，最后 Ctrl-D 退出。（`testPythonREPL`）

### 4.5 tmux

- [ ] 编辑这个连接，打开"自动 attach tmux"，重新连接。→ tmux 状态栏在最底行，并且**不会**随输出一起滚走。分屏（锁定 Ctrl 后按 b，再按 `%`）后，两个窗格各自独立滚动。（`testNestedTmux`）

### 4.6 只有真机能验证的

这一节是测试台完全够不到的部分，请重点记录：

- [ ] **中文输入法组字**：用系统拼音输入法，分别在 shell（`cat -v`）和 vim 插入模式里输入"你好世界"。记录以下几点：
  - 候选栏是否出现；
  - 上屏前拼音字母是否已经发给主机（`cat -v` 里会显示出来）；
  - 选字后到达主机的内容是否正确。

  这一项对应 `.scratch/editing-e2e/issues/02-ime-composition.md`。只要出现字母先上屏的情况，就说明需要 `UITextInput` 的 marked text 支持。
- [ ] **属性绘制**：执行
  `printf '\e[7m反色\e[0m \e[4m下划线\e[0m \e[2m暗淡\e[0m \e[3m斜体\e[0m \e[1m粗体\e[0m\n'`。
  分别在浅色和深色主题下各看一次：反色是用前景色做背景的实心块，下划线贴合字的底部，暗淡比正常文字浅，斜体有倾斜。
- [ ] **隐藏光标**：在 `less long.txt` 或 htop 里，光标块**不应**出现在屏幕某个位置；退出后光标恢复显示。
- [ ] **线框和宽字符对齐**：mc、tree（`tree ~/device`）、`sqlite3` 里执行 `.mode box` 再 `select 1,'中文';`。→ 横线和竖线连续、没有缝隙，中文列对齐。
- [ ] **手势**：
  - 长按选择文本、复制、粘贴；
  - 在 vim 里点击一个位置，记录光标是否移过去，同时记下 `:set ttymouse?` 的输出。Muxi 只发 SGR 格式的鼠标上报，vim 只有选了 `sgr` 才会收到点击，这一项用来确认真机上的实际情况；
  - 普通 shell 下上下滑动浏览历史。
- [ ] **旋转屏幕、弹出或收起键盘**：分别在 vim 和 htop 里做一次，界面按新尺寸完整重绘，没有残留。

### 4.7 性能与手感（请用 Release 构建）

- [ ] **`seq 1 200000`** → 滚动流畅、界面不卡，结束后能立刻继续输入。修复前，历史区满 5000 行之后每行都要搬移整个历史，长输出会越来越慢。
- [ ] **`cat long.txt` 连续执行几次，并在输出过程中向上滑动历史** → 没有掉帧和明显卡顿。
- [ ] **在 vim 里按住 `j` 快速滚动，并按 Ctrl-F / Ctrl-B 翻页** → 跟手，没有拖影。
- [ ] **打字延迟**：在 shell 里快速连续输入，从按下到字出现应该没有可感知的延迟。

有条件的话，用 Instruments 的 Time Profiler 加 os_signpost（子系统 `dev.imali.Muxi`，类别 `TerminalPipeline`）录一段 `seq 1 200000`，看主线程上的 `TerminalView.apply` / `draw` 耗时。

## 5. 预发布与合并

推送预发布 tag（PR 里的 workflow 会自动发布为 prerelease，不涉及 main）：

```sh
git fetch origin claude/dazzling-fermat-4096z1
git tag v0.1.0-beta.1 origin/claude/dazzling-fermat-4096z1
git push origin v0.1.0-beta.1
```

合并前还要做完：
- 第 2 节的编译和 MuxiTests；
- `graphify update .`；
- 第 4 节没有阻断性问题。

## 6. 反馈格式

每个问题一条，贴到 PR #9 的评论里，或者在 `.scratch/editing-e2e/issues/` 下新建一个 issue 文件：

```text
设备 / 系统：iPhone 15 Pro / iOS 26.x
提交：<git rev-parse --short HEAD>
清单项：4.4 top
步骤：…
预期：…
实际：…（截图或录屏）
```

**把画面问题变成可重放的测试用例：** 在测试主机上用 `script` 录下程序的原始输出：

```sh
script -q -f /tmp/rec.log -c 'top -d 60'     # 复现后按 q 退出
```

然后在 Mac 上执行 `docker cp muxi-device-host:/tmp/rec.log .` 取出文件，附在反馈里。这份字节流可以原样放进测试台，用 `assertRendersLikeOracle` 和 tmux 逐格比对，从而判断问题出在解析器和缓冲区（测试台能复现），还是出在绘制层（只有真机才出现）。

## 7. 收尾

```sh
Scripts/device-host.sh stop
```

最后在 Muxi 的 设置 → 已知主机 里，移除 `<Mac 的地址>:2222` 这条记录。
