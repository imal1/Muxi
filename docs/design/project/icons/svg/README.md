# Icon Composer 用图层（SVG，1024×1024）

全部是 1024×1024 画布、元素位置已对齐，直接叠加即可，无需再调位置。

## 建议图层顺序（自下而上）

浅色外观
1. `bg-light.svg` — 背景（也可在 Icon Composer 里改用它自带的 Background 渐变）
2. `mark-cursor-light.svg` — 绿色光标块
3. `mark-chevron-light.svg` — 深色箭头

深色外观
1. `bg-dark.svg`
2. `mark-cursor-dark.svg`
3. `mark-chevron-dark.svg`

## 注意

- 前景两层背景透明，Icon Composer 会自己加高光、阴影、玻璃质感——**不要**再叠我之前 PNG 里的那些光效。
- Tinted / 单色外观由 Icon Composer 从前景图层自动生成，不用单独提供。
- 圆角同样由系统裁切，SVG 里是满幅方形，正确。
- 箭头是描边路径（stroke-width 63.4 @1024）。若 Icon Composer 对描边有意见，在 Illustrator/Figma 里 Outline Stroke 转成填充路径再导入。

`icons/light|dark|tinted/*.png` 是传统 assets 目录用的旧格式，走 Icon Composer 可以忽略。
