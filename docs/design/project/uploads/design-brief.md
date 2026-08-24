# Handoff — Muxi iOS UI「塑料感」重设计（v2，可直接投给 Claude Design）

**日期**：2026-08-24
**项目**：Muxi（本地路径 `/Users/imali/Projects/Muxi`）
**替代**：`muxi-ui-plastic-feel-handoff.md`（v1）。v1 的第 3 节成因分析和第 5 节未决项已被源码推翻或回答，以本文为准。

---

## 0. 给 Claude Design 的一句话任务

现有设计档 `docs/design/project/Muxi 终端.dc.html` 声明了一整套表面深度 token，然后把每一个都设成了 `none` / `transparent`。请把这套 token 补成实值，并按 iOS 27 的材质规范重做——**iOS 27 在「边缘描边加深、镜面高光更亮」这条上的改动，恰好就是本项目塑料感的解药，请重点吃透这一块**。

---

## 1. Muxi 是什么（v1 未决项，已回答）

来源 `CONTEXT.md`。

一个 **iOS 远程终端**。用户从手机连到远程机器上的 shell。

术语（设计稿里的文案应当遵守这套词汇）：

| 词 | 含义 | 不要叫成 |
|---|---|---|
| **Session** | 一条活的字节流，一个 Transport + 一个终端缓冲区。用户「回到」的东西，主屏的一等名词 | connection / tab / terminal |
| **Host** | 一台能连到的远程机器 | server / box / machine |
| **Profile** | 连到 Host 的保存配置（地址、端口、用户、凭据、Transport、环境、tmux 选项） | connection / config |
| **Transport** | 承载 Session 的字节流实现。只有 SSH 和 Mosh 两种，按 Profile 选定，不中途切换 | protocol / backend |
| **Stage** | 建立 Session 过程中一个已完成、可观察的步骤，由 Transport 实时上报 | step / phase / progress |
| **Unconfirmed text** | 本地已回显、Host 未确认的字符。只有 Mosh 会产生 | predicted text / local echo |

**九个屏**（设计档自己的 state machine，第 799-803 行）：

`home`（Session 列表）、`edit`（Profile 编辑器）、`connecting`（Stage 逐条上报）、`term`（终端本体）、`error`（失败 + 日志）、`settings`、`fonts`（字体设置 + 预览）、`keys`（密钥库）、`grid`（Session 宫格切换）。

核心屏设计不再被阻塞。

---

## 2. 真正的成因（v1 第 3 节作废）

v1 把塑料感归给「模拟器掩盖的色域/阴影/圆角问题」。查过源码后：**圆角已经全是 `.continuous`，阴影已经是双层，色彩管理没问题。这些都不是原因。**

原因在设计档自己身上。`Muxi 终端.dc.html` 的 `:root`（第 20-29 行）与 `[data-theme="night"]`（第 39-48 行）声明了一整套深度 token，两个主题全部为空：

| Token | 日间 | 夜间 | 本该是什么 |
|---|---|---|---|
| `--keyEdge` | `transparent` | `transparent` | 按键顶部镜面高光 |
| `--keyBorder` | `transparent` | `transparent` | 按键描边 |
| `--keyLift` | `none` | `none` | 按键抬起阴影 |
| `--keyDown` | `none` | `none` | 按键按下状态 |
| `--segLift` | `none` | `none` | 分段控件选中块的抬起 |
| `--inkShadow` | `none` | `none` | 文字/图标投影 |
| `--accentShadow` | `none` | `none` | 主按钮投影 |
| `--accentGrad` | `var(--accent)` | `var(--accent)` | 主按钮渐变（现为纯色） |

这些槽位是**接好线的**——第 787-788 行的按键渲染逐个按名字读 `keyEdge`、`keyLift`、`accentShadow`、`segLift`。所以这是一套建好之后被清零的系统，不是没设计过。

后果：每一个「抬起」的表面都是一块没有光的纯色填充。Mac 上色彩管理过的 sRGB 面板会掩盖这一点；OLED 面板不会——纯色填充没有任何东西可反射。

**推论：把当前设计档 100% 还原，就得到现在这个塑料感的 app。所以要动的是设计，不是实现。**

另外全档只有一处玻璃：第 522 行 `backdrop-filter:blur(2px)` 的连接中遮罩。**Liquid Glass 在现有设计里等于不存在。**

---

## 3. 已锁定的决策（v1 保留，不再讨论）

| 决策项 | 选定值 |
|---|---|
| 设计画布范围 | 基础层 + 组件库 + 核心屏（完整走一遍） |
| Liquid Glass 强度 | 克制：只在导航层。Tab Bar / 工具栏 / 弹层用玻璃；内容区走实体材质做层级 |
| 技术栈 | SwiftUI 原生 |

新增约束：

- **两个主题都要给值。** 日间是暖纸（`--desk:#E7E3DA` / `--ink:#24221E`），夜间是暖碳（`--desk:#0B0A09` / `--ink:#EDE8DC`）。这套暖色基调用户满意，不要改成冷灰。
- **强调色是绿的**（日 `#3E7A55` / 夜 `#7FBF92`），设计档还带了 orange / amber / blue 三套备选强调色（第 706-719 行），换色时深度 token 不能跟着崩。
- **夜间主题上阴影是无效的**。桌面近纯黑，OLED 上投影等于不存在。夜间的层级只能靠边缘高光和表面亮度差建立——这一条请当硬约束设计。

---

## 4. 本轮的重点：iOS 27（用户明确要求加重）

用户要求**更多地采用 iOS 27 新设计规范，尤其在塑料感这一块**。已核实的 iOS 27（2026-06 WWDC）相关事实：

### 4.1 直接治塑料感的

- **加深的边缘描边 + 更亮的镜面高光（specular highlight）**，Apple 给的目的原话是「更强的分离度与体积感」。**这条和本项目的 `--keyEdge` / `--keyBorder` 是同一个问题的两种说法。请把它当本轮设计的主线。**
- **改进的内容扩散（diffusion）**：玻璃对复杂背景的漫射更有效，可读性提升。终端是满屏高对比字符，是最需要 diffusion 的背景。
- **图标渲染更锐利**，新增可选择性应用的**折射（refraction）**特性。

### 4.2 新的硬约束

- **用户可调透明度滑杆**：系统设置里可从 ultra clear 调到 fully tinted。**设计必须在整个区间的两个极端都成立**——ultra clear 下终端字符透过玻璃仍可读，fully tinted 下层级不能塌。请对每个玻璃面给出两端的表现。
- **无障碍**：自动响应 Reduce Transparency / Increase Contrast。请为每个玻璃面指定一个不透明回退。
- **统一工具栏**：内容滚动到浮动栏下方时顶部出现统一工具栏保证可读性。`home` 和 `settings` 的滚动区适用。
- **搜索回归 Tab Bar**：iOS 26 曾把搜索从 tab bar 分离，iOS 27 移回。`home` 目前是右上角一个 44pt 圆形搜索按钮（`HomeView.swift:157`），需要按新模式重新考虑位置。

### 4.3 Muxi 的具体着陆点

按「玻璃只在导航层」的锁定决策：

**走玻璃**：`term` 屏顶部状态条、`KeyToolbar`（终端键盘条）、AI drawer、`grid` 的覆盖层、`connecting` 的遮罩（已有 `blur(2px)`，太弱）。

**走实体材质**：`home` 的 Session 卡片、`settings` / `edit` 的分组卡片、`SunkenBlock`（代码块、日志、known hosts）、`DesignChip`。这些要靠 `--edge` + 阴影 + 表面亮度差建立层级，不靠玻璃。

**最需要物理感的是键盘**：`KeyToolbar` 的 44pt 按键是用户手指唯一持续接触的东西，而它现在 `--keyEdge`、`--keyLift`、`--keyDown` 三项全空。请把按键当作本轮的标杆组件来设计——抬起态、按下态、高光、边缘，四样都要有实值。

---

## 5. 请求交付物

按顺序：

1. **基础层**：把第 2 节表格里的 8 个 token 补成实值，日夜各一套。外加一个新 token：卡片/按钮/按键通用的顶部镜面高光（实现侧已临时命名为 `--edge`）。每个值请标注它在 iOS 27 的哪条规范下成立。
2. **组件库**：卡片、行、chip、按钮（主/次）、分段控件、sunken block、按键、导航条。每个都要：日 + 夜 × 常态 + 按下态；玻璃件另加透明度滑杆两端 + Reduce Transparency 回退。
3. **核心屏**：九屏，优先级 `term` > `home` > `connecting` > `edit` > 其余。
4. 交付形式沿用现有的 `.dc.html`，保持 CSS 自定义属性的名字不变（实现侧的 `TerminalTheme` 属性名是逐个照抄这些 token 名的，改名会连带改一堆 Swift）。

**验收方式**：每个 token 是一个可以和设计档对数的值（hex、pt、radius、weight）。上一轮的验收标准是行为性的，那就是为什么会有这一轮。

---

## 6. 实现侧现状（设计版本到位后会被替换）

在等设计期间，代码里落了一版**临时的、从源码推出来的估值**，好让真机上能先看出方向。设计定稿后请直接覆盖：

- `TerminalTheme.edge` — 顶部高光。日 `#FFFFFF @ .75`，夜 `#F0EBDE @ .14`
- `TerminalTheme.paper.cardShadow` 第二层 — 改为 `radius: 5, y: 5, alpha .10`
- `View.themeEdge(_:cornerRadius:)`（`DesignSystem.swift`）— 顶端到中线的 1pt 渐变描边，已套用在 `DesignCard` / `DesignButtonStyle` / 终端按键
- `theme.keyShadow` — 本来定义了没有消费者，现已接到按键上，按下时归零
- 全 app 加了 haptics（此前一处都没有）

**顺带修掉的一个真 bug**：`--card` 日间是 `0 1px 2px rgba(38,34,28,.05), 0 8px 20px -12px rgba(38,34,28,.12)`。第二层的 `-12px` 是 spread，在模糊之前把阴影形状每边收 12pt——卡片才 ~50pt 高，收完基本只剩紧贴卡片下沿的一点抬起。SwiftUI 没有 spread，移植时把 spread 丢了、blur 原样保留，于是真机上每张卡片都套着一圈灰晕。**新设计如果继续用 CSS spread，请在设计档里额外注明「SwiftUI 等效值」，否则同样的坑会再踩一次。**

---

## 7. 不要做的事

- **不要做多变体真机对比页**（4~6 变体并排推真机肉眼比）。用户在 v1 阶段已明确否决，不要再提。
- **不要改暖色基调**，不要把绿强调色换掉。
- **不要在内容区上玻璃**（锁定决策）。
- **不要靠夜间阴影做层级**——OLED 上无效。
- **不要渲染或截图 `.dc.html`**（`docs/design/README.md` 的要求）：尺寸和颜色在源码里都写死了，截图给不出新信息。

---

## 8. 参考来源

- [Here's How Liquid Glass Is Changing in iOS 27 — MacRumors](https://www.macrumors.com/2026/06/10/how-liquid-glass-is-changing-in-ios-27/)
- [Apple Liquid Glass iOS 27: WWDC 2026 Brings Refinements Developers Must Adopt Today — TechTimes](https://www.techtimes.com/articles/317975/20260608/apple-liquid-glass-ios-27-wwdc-2026-brings-refinements-developers-must-adopt-today.htm)
- [Corner concentricity in SwiftUI on iOS 26 — Nil Coalescing](https://nilcoalescing.com/blog/ConcentricRectangleInSwiftUI/)
- [How to Get the Screen Corner Radius in iOS 26 with concentricCornerRadii](https://swiftuisnippets.wordpress.com/2026/08/06/how-to-get-the-screen-corner-radius-in-ios-26-with-concentriccornerradii/)
- [Apple introduces a delightful and elegant new software design — Apple Newsroom](https://www.apple.com/newsroom/2025/06/apple-introduces-a-delightful-and-elegant-new-software-design/)

实现阶段需要核实版本的 API：`.glassEffect`、`GlassEffectContainer`、`ConcentricRectangle`、`concentricCornerRadii`、`RoundedRectangle(style: .continuous)`。

仓库内既有文档：`CONTEXT.md`、`docs/adr/`、`docs/agents/`、`.scratch/design-fidelity/`、`.scratch/plastic-feel/findings.md`、`graphify-out/`
