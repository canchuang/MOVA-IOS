# MOVA · 原生 SwiftUI

从 MOVA React 电影购票原型迁移的独立 iPhone / iPad 应用工程。保留浅灰底、橙红主色、圆角卡片与「电影／影院／我的」三栏信息架构，使用 SwiftUI 原生页面、导航、弹窗和键盘。

版本：0.2.1 (5) · 最低 iOS / iPadOS 17。

## 在 iPad 上打开

1. 下载仓库根目录的 **MOVA-SwiftUI.zip**，保存到「文件」。
2. 点按 ZIP 解压，得到 **MOVA.swiftpm**。
3. 用 Swift Playgrounds 打开这个 `.swiftpm` 工程，点顶部运行。
4. 若文件 App 没有直接关联，可在 Swift Playgrounds 的「打开／浏览」中选择它；不要只打开 `Package.swift` 文本。

无需模型 API、付款账户或外部服务器。不能把 `.swiftpm` 当作已签名的 IPA 安装；App Store 签名与上架是后续工作。

## 已迁移的流程

- 启动页 → 电影推荐 → 热映／待映／评分排行 → 搜索 → 影片详情、简介展开、剧照、想看、看过、影评。
- 影院列表、按距离／价格排序、区域筛选 → 影院详情 → 排片。
- 按日期、制式、时间／价格／距离筛选 → 按时间／影院切换 → 全景／放大选座、连座推荐、更换场次。
- 选座 → 结算 → 优惠券 → 模拟支付 → 支付成功 → 电子票 → 订单与继续支付／取消。
- 我的想看、已看、预约抢票偏好、上映提醒开关、优惠券、通知偏好、支付方式、昵称与设置。
- iPad 宽屏侧栏，窄屏原生 TabView；使用同一导航路径与状态应对尺寸变化。

## 响应式与中文排版

- 按窗口实际宽度调整边距、海报列数、卡片排列与侧栏；iPad 分屏也按可用宽度适配。
- 窄屏操作区自动纵排；标签整块换行；阅读和支付内容设置最大行宽，避免平板上文字过度拉长。
- 标题、正文和主要按钮按实际字体测量断行，优先避免单字成行，同时约束行首闭标点、行尾开标点。
- 跟随系统字体大小；辅助功能大字号使用单列，并允许卡片与按钮随文字增高。
- 断行仅影响显示；昵称、影评与订单原文不插入隐藏字符。正在编辑的内容继续使用系统编辑器。

## 电影详情的固定切换栏

电影名称下方的「详情／影院」固定在页面顶部，两个内容区分别滚动。点击「查找场次」直接切到影院，不新增导航层级；从影院入口进入影片排片，也能点「详情」返回。切换时保留简介展开、各自滚动位置、日期、制式和排序；选座返回后仍停留在影院内容区。

## 状态与数据

- 订单、选座草稿、收藏、预约、影评、昵称、偏好用 Codable JSON 原子写入 Application Support/MOVA。
- 支付金额使用整数“分”计算；未满门槛或已核销的优惠券不能重复使用。
- 待支付订单锁座10分钟，前台定时检查，恢复前台与重新启动时再次检查。取消／超时释放座位；已支付订单保留座位。
- 多个待支付订单使用同一优惠券时，只有先支付的订单能核销；后一个订单须手动移除已用券并确认新金额，不会静默加价。
- 浏览器 localStorage 不会自动导入原生设备；原生版从独立数据开始。
- 读取失败时保留原文件并阻止覆盖，可在设置中重试；清空数据需要二次确认。

## Mac / Xcode

打开 `NativeValidation/MOVA.xcodeproj`，选择 **MOVA** scheme 与 iPhone 或 iPad 模拟器运行。Xcode 工程直接引用 `.swiftpm` 内同一份 Swift 源码和图片，无重复实现。

```sh
xcodebuild -project NativeValidation/MOVA.xcodeproj -scheme MOVA \
  -sdk iphonesimulator -configuration Debug CODE_SIGNING_ALLOWED=NO build
```

核心规则检查：

```sh
swiftc -parse-as-library -swift-version 5 \
  MOVA.swiftpm/Sources/AppModule/Core/*.swift Validation/CoreChecks.swift Validation/JourneyChecks.swift \
  -o /tmp/mova-checks
/tmp/mova-checks
```

GitHub Actions 自动运行核心规则及购票流程检查、751项响应式／断行检查，以及原生 App 和测试包的模拟器编译，并提供工程 ZIP 与日志。真实 UIKit 字体与界面运行测试可在 Actions 的 Run workflow 中勾选 `run_simulator` 执行。

本轮云端模拟器卡在系统数据迁移并超时，未进入运行测试；不能据此声称真实字体和实机布局已验收。请在 iPad 中按 `docs/MIGRATION.md` 的设备验收清单确认。

## 工程目录

- `MOVA.swiftpm/`：可在 Swift Playgrounds 打开的原生 App。
- `Sources/AppModule/Core/`（位于 `.swiftpm` 内）：纯 Foundation 模型、计价、锁座、订单状态、序列化。
- `NativeValidation/`：签名无关的 Xcode 构建入口。
- `Validation/CoreChecks.swift`：金额、冲突、过期、重复支付、序列化等回归检查。
- `Validation/ResponsiveChecks.swift`：窗口宽度、列数与中文断行回归检查。
- `NativeValidation/Tests/TypographyTests.swift`：iOS 真实字体、字号、行宽与高度检查。
- `scripts/generate_project.py`：从共享源文件生成 Xcode 工程；新增 Swift 文件后运行。
- `docs/MIGRATION.md`：React 对照、限制与设备验收步骤。

## 演示边界

影片、评分、影院、地址、距离与排片沿用原型样例，不是实时上映信息。支付、预约、条码与社区均为本地演示；不会真实扣款、出票、自动抢票、公开发布影评或发送系统推送。原型没有提供预告视频文件，当前仅显示封面与说明。

设计：颜夕和。原型图片来自用户提供的 MOVA 设计资料；本仓库不额外授予第三方电影海报的版权许可。

## 0.2.1 购票效率与订单闭环

- 场次支持人数、单张预算、晚间时段、连座筛选，显示散场时间、服务费口径和本地退改规则。过时场次不能下单。
- 进入场次预选连座，可手选或换一组；选座页显示位置解释与同日可用替代场次，切换需确认。
- 支付后先进入出票中；可通过“演示异常流程”测试支付失败、出票失败。出票完成前不提供票码。
- 退款确认后进入处理中，完成后释放座位和恢复优惠券；开场前1小时支持指定示例影院自助退款与同影院等价场次改签。改签原子执行，失败保留原票。
- 订单进度写入本地文件，重启后按时间继续；旧版已支付订单可正常读取。
- 排片、余座、支付、出票、退款与改签均为本地模拟，不连接真实票务平台。实际 iPad 触控和系统字体运行验收仍待完成。

## 0.2.1 主按钮点击修复

共用红色主按钮改用 SwiftUI 原生 Text 标签，完整背景和点击范围放在 Button 标签内部；不再用 UIKit 文字桥接层承载按钮标签。主按钮至少54点高，保留不可用状态，并让短按钮文字缩放保持单行。

新增 `MOVAButtonTests` UI 测试：真实点击正文按钮的中央、左右边缘、底部固定按钮、弹窗内按钮；验证回调次数及禁用状态。默认 CI 编译这些测试；实际点击测试需手动开启 Run workflow 的 `run_simulator` 或在 Xcode 运行测试。本轮编译检查不代表已在用户 iPad 上确认触控。
