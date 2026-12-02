# MOVA React → SwiftUI 迁移记录

日期：2026-12-02。原生版本 0.1.0 (1)。

## 基线

React 来源为 MOVA 已发布站点的源仓库提交 `4d0529d9b8681faa7ee040da264b104d2e1b829c`。核对了 `src/main.jsx`、`src/model.js` 和 `public/assets`；移植10张原型素材。未将网页套入 WebView。

Swift Playgrounds 的 `AppleProductTypes` manifest 结构参考现有可访问的 LUCID-IOS 工程；MOVA 使用独立 bundle identifier、数据路径和 App 入口。

## 映射

| React | SwiftUI |
|---|---|
| hash route | `Route` + `NavigationStack` |
| 三栏菜单 | iPhone `TabView` / iPad 宽屏侧栏 |
| localStorage | `AppSnapshot` + 原子 JSON 文件 |
| CSS 圆角与底部浮层 | 原生卡片 + `safeAreaInset` + Material |
| 日期、制式、排序弹层 | 原生 Picker / 日期滚动条 |
| 选座矩阵 | 可访问性标签按钮、水平滚动、缩放切换、捏合手势 |
| JavaScript 小数价格 | Int 分计价与优惠券核销 |
| 模拟付款 | 单次任务与幂等订单转换 |
| 10分钟倒计时 | 真实时间戳，启动、恢复前台、每秒检查 |
| 昵称登录 | 无真实身份服务的本地影迷档案 |
| 影评 | 原生 TextEditor 与本地影评列表 |

## 设备验收

1. 首次运行进入电影页；填写昵称后显示推荐卡。
2. 打开生化危机 → 查找场次 → 星光影城12:40 → 选择 G5、G6。
3. 验证合计 ¥91；选电影之夜券，支付页显示 ¥81。
4. 切换支付宝、模拟支付，显示成功和 G5/G6 票券；重启 App 后仍可查看。
5. 新订单取消后同场同日座位可再次选择；等10分钟或重启后超时订单关闭。
6. 1至4人连座不得选已售位置，不跨中间过道；已售座位不可点击。
7. 同一券的两个待支付订单：第一个支付后，第二个只能显式移除优惠券并再次确认金额。
8. iPad 横屏→竖屏→横屏，在选座、支付和文本编辑中检查导航、草稿与键盘。
9. 打开待映片预约，设置影院、日期、人数、预算；重启后还原，取消与上映提醒开关可用。
10. 搜索、想看、看过、发布影评、点赞、通知偏好、默认支付方式保存后重启检查。

## 当前验证边界

- 本地 Swift 编译器可检查全部 Swift 源码语法，以及编译执行纯 Foundation 核心规则。
- iOS 模拟器编译由仓库的 `MOVA native validation` 工作流执行，结果以 Actions 对应提交为准。
- 未在用户 iPad 实机上运行；横竖屏触控、键盘与 Swift Playgrounds 导入需要按上方清单验收。
- 真实支付、排片接口、账号、云同步、推送、App Store 签名／商品／发布尚未接入。
