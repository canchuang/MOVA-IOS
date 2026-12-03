import SwiftUI

struct MineView: View {
    @EnvironmentObject private var store: MOVAStore
    @EnvironmentObject private var router: Router
    var body: some View {
        Page {
            HStack(spacing: 16) {
                Button { router.sheet = .profile } label: { Text(store.snapshot.nickname.isEmpty ? "M" : String(store.snapshot.nickname.prefix(1))).font(.title2.bold()).foregroundStyle(Palette.accent).frame(width: 56, height: 56).background(Palette.accent.opacity(0.08), in: Circle()).overlay(Circle().strokeBorder(Palette.accent.opacity(0.4))) }.accessibilityLabel("编辑昵称")
                VStack(alignment: .leading, spacing: 6) { ChineseText(store.snapshot.nickname.isEmpty ? "登录 MOVA" : store.snapshot.nickname, style: .title2, weight: .bold); Text("影迷 · " + store.snapshot.preferences.city).font(.caption).foregroundStyle(Palette.muted) }.frame(maxWidth: .infinity, alignment: .leading)
                NavigationLink(value: Route.settings) { Image(systemName: "gearshape").font(.title3) }.accessibilityLabel("设置")
            }.padding(.vertical, 12)
            AdaptiveRow(threshold: 340) { collection("想看", ids: store.snapshot.wishes, route: .wishes); collection("已看", ids: store.snapshot.seen, route: .seen) }
            HStack { Heading(title: "我的订单"); Spacer(); NavigationLink("全部", value: Route.orders).font(.subheadline) }
            if store.snapshot.orders.isEmpty { ChineseText("还没有电影订单，选一部喜欢的吧。", style: .subheadline, color: .secondaryLabel, alignment: .center).frame(maxWidth: .infinity).surface() }
            ForEach(store.snapshot.orders.prefix(2)) { order in OrderCard(order: order) }
            menu("优惠券", "ticket", .coupons, detail: "\(Catalog.coupons.count - store.snapshot.usedCoupons.count)张可用")
            menu("预约抢票", "clock", .reservations)
            menu("上映提醒", "bell", .reminders)
            menu("通知", "bell.badge", .notifications)
            menu("支付方式", "creditcard", .paymentMethods)
            menu("关于 MOVA", "info.circle", .about)
        }
    }
    private func collection(_ title: String, ids: Set<String>, route: Route) -> some View {
        NavigationLink(value: route) {
            VStack(alignment: .leading, spacing: 10) {
                Text(title).font(.subheadline.bold())
                HStack(spacing: 0) { ForEach(Catalog.movies.filter { ids.contains($0.id) }.prefix(3)) { movie in Poster(movie: movie).frame(width: 38) }; if ids.isEmpty { Image(systemName: "plus").foregroundStyle(Palette.line).frame(height: 50) }; Spacer(minLength: 0) }.frame(height: 56).clipped()
                Text("\(ids.count)部影片").font(.caption).foregroundStyle(Palette.muted)
            }.frame(maxWidth: .infinity, alignment: .leading).surface()
        }.buttonStyle(.plain)
    }
    private func menu(_ title: String, _ icon: String, _ route: Route, detail: String? = nil) -> some View {
        NavigationLink(value: route) { HStack { Image(systemName: icon).font(.subheadline); VStack(alignment: .leading, spacing: 5) { ChineseText(title, style: .subheadline); if let detail { ChineseText(detail, style: .caption1, color: UIColor(Palette.accent)) } }.frame(maxWidth: .infinity, alignment: .leading); Image(systemName: "chevron.right").font(.caption).foregroundStyle(Palette.muted) }.surface() }.buttonStyle(.plain)
    }
}
struct CollectionView: View {
    let seen: Bool
    @EnvironmentObject private var store: MOVAStore
    private var movies: [Movie] { let ids = seen ? store.snapshot.seen : store.snapshot.wishes; return Catalog.movies.filter { ids.contains($0.id) } }
    var body: some View { Page { if movies.isEmpty { EmptyMessage(title: seen ? "记录银幕记忆" : "收藏下一次心动", detail: "在电影详情页轻触对应按钮即可加入。") } else { MovieGrid(movies: movies) } }.navigationTitle(seen ? "已看过的电影" : "我的想看") }
}
struct ProfileEditor: View {
    @EnvironmentObject private var store: MOVAStore
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    var body: some View {
        Page {
            Artwork(name: "logo").frame(width: 90, height: 68).clipped().frame(maxWidth: .infinity)
            ChineseText("好电影，值得相遇。", style: .title2, weight: .bold, alignment: .center).frame(maxWidth: .infinity)
            TextField("你的影迷昵称", text: $name).textFieldStyle(.roundedBorder).textContentType(.nickname).submitLabel(.done).onSubmit(save)
            PrimaryButton(title: "保存昵称", disabled: name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, action: save)
            InfoNotice(text: "这是本地演示档案，无需手机号，也不会创建真实账户。")
        }.navigationTitle("影迷档案").onAppear { name = store.snapshot.nickname }.onChange(of: name) { _, value in if value.count > 20 { name = String(value.prefix(20)) } }
    }
    private func save() { let clean = name.trimmingCharacters(in: .whitespacesAndNewlines); guard !clean.isEmpty else { return }; store.commit { $0.nickname = clean }; if store.snapshot.nickname == clean { dismiss() } }
}
struct CityPicker: View {
    @EnvironmentObject private var store: MOVAStore
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        Page {
            AdaptiveGrid() { ForEach(["杭州", "上海", "北京", "广州", "深圳", "成都"], id: \.self) { city in
                Button { store.commit { $0.preferences.city = city }; dismiss() } label: { ChineseText(city, style: .subheadline, weight: .semibold, color: city == store.snapshot.preferences.city ? UIColor(Palette.accent) : .label, alignment: .center).frame(maxWidth: .infinity).surface() }
            } }
            InfoNotice(text: "城市选择用于演示，影院和排片仍展示杭州样例。")
        }.navigationTitle("选择城市")
    }
}
struct CouponsView: View {
    @EnvironmentObject private var store: MOVAStore
    var body: some View { Page { Heading(title: "让好电影，更近一点。"); ForEach(Catalog.coupons) { coupon in CouponCard(coupon: coupon, used: store.snapshot.usedCoupons.contains(coupon.id)).opacity(store.snapshot.usedCoupons.contains(coupon.id) ? 0.45 : 1) }; InfoNotice(text: "每单限用一张，支付完成后核销。") }.navigationTitle("优惠券") }
}
struct ReservationsView: View {
    var remindersOnly = false
    @EnvironmentObject private var store: MOVAStore
    private var reservations: [Reservation] { store.snapshot.reservations.filter { !remindersOnly || $0.reminderEnabled } }
    var body: some View {
        Page {
            InfoNotice(text: "保存观影偏好与提醒状态；演示版不会自动抢票、扣款或发送系统推送。")
            if reservations.isEmpty { EmptyMessage(title: remindersOnly ? "暂无上映提醒" : "预约下一场期待", detail: "在待映电影详情页设置影院、人数和预算。") }
            ForEach(reservations) { reservation in
                VStack(alignment: .leading, spacing: 12) {
                    ChineseText(Catalog.movie(reservation.movieID).title, style: .headline, weight: .semibold)
                    ChineseText(Catalog.cinema(reservation.cinemaID).name + " · \(reservation.count)人", style: .subheadline)
                    ChineseText(DayKey.label(reservation.day) + " · 单张最高 " + Money.text(reservation.budgetCents), style: .caption1, color: .secondaryLabel)
                    Toggle("上映提醒", isOn: Binding(get: { store.snapshot.reservations.first { $0.id == reservation.id }?.reminderEnabled ?? false }, set: { enabled in store.commit { if let i = $0.reservations.firstIndex(where: { $0.id == reservation.id }) { $0.reservations[i].reminderEnabled = enabled } } })).font(.subheadline)
                    Button("取消预约", role: .destructive) { store.commit { $0.reservations.removeAll { $0.id == reservation.id } } }.font(.caption)
                }.frame(maxWidth: .infinity, alignment: .leading).surface()
            }
        }.navigationTitle(remindersOnly ? "上映提醒" : "预约抢票")
    }
}
struct ReservationEditor: View {
    let movieID: String
    @EnvironmentObject private var store: MOVAStore
    @Environment(\.dismiss) private var dismiss
    @State private var cinema = Catalog.cinemas[0].id
    @State private var date = Date()
    @State private var count = 2
    @State private var budget = 60
    var body: some View {
        Form {
            Section { ChineseText(Catalog.movie(movieID).title, style: .headline, weight: .semibold) } header: { Text("为期待，留个位置。") }
            Section {
                Picker("意向影院", selection: $cinema) { ForEach(Catalog.cinemas) { Text($0.name).tag($0.id) } }
                DatePicker("意向观影日", selection: $date, in: Date()..., displayedComponents: .date)
                Stepper("观影人数：\(count)人", value: $count, in: 1...4)
                Stepper("单张预算：¥\(budget)", value: $budget, in: 20...300, step: 5)
            }
            Section { Button("保存预约与提醒") {
                let value = Reservation(movieID: movieID, cinemaID: cinema, day: DayKey.string(date), count: count, budgetCents: budget * 100)
                store.saveReservation(value)
                if store.snapshot.reservations.contains(where: { $0.id == value.id }) { dismiss() }
            } } footer: { Text("开售后提醒、连座优先为偏好设置，不会产生真实自动购票。") }
        }.navigationTitle("预约抢票")
    }
}
struct NotificationsView: View {
    @EnvironmentObject private var store: MOVAStore
    var body: some View {
        Page {
            VStack {
                Toggle(isOn: preference(\.orderNotifications)) { ChineseText("订单与票券通知", style: .subheadline) }
                Divider(); Toggle(isOn: preference(\.releaseNotifications)) { ChineseText("上映与开售提醒", style: .subheadline) }
                Divider(); Toggle(isOn: preference(\.recommendations)) { ChineseText("个性化电影推荐", style: .subheadline) }
            }.font(.subheadline).surface()
            InfoNotice(text: "通知偏好保存在设备中，当前没有接入系统推送服务。")
            Heading(title: "消息")
            ForEach(store.snapshot.orders.filter { $0.status == .paid }) { order in NavigationLink(value: Route.ticket(order.id)) { Label { ChineseText("\(order.movie.title) · 电子票已就绪", style: .subheadline) } icon: { Image(systemName: "checkmark.circle") }.frame(maxWidth: .infinity, alignment: .leading).surface() }.buttonStyle(.plain) }
        }.navigationTitle("通知")
    }
    private func preference(_ key: WritableKeyPath<Preferences, Bool>) -> Binding<Bool> { Binding(get: { store.snapshot.preferences[keyPath: key] }, set: { value in store.commit { $0.preferences[keyPath: key] = value } }) }
}
struct PaymentMethodsView: View {
    @EnvironmentObject private var store: MOVAStore
    var body: some View { Page { ChineseText("选择默认支付方式", style: .subheadline, color: .secondaryLabel); ForEach(PaymentMethod.allCases) { method in PaymentMethodRow(method: method, selected: store.snapshot.preferences.payment == method) { store.commit { $0.preferences.payment = method } } }; InfoNotice(text: "演示账户，无需绑定银行卡或真实付款信息。") }.navigationTitle("支付方式") }
}
struct SettingsView: View {
    @EnvironmentObject private var store: MOVAStore
    @EnvironmentObject private var router: Router
    @State private var reset = false
    var body: some View {
        Form {
            Section {
                Button("个人资料") { router.sheet = .profile }
                Button("所在城市：" + store.snapshot.preferences.city) { router.sheet = .city }
                NavigationLink("通知偏好", value: Route.notifications)
                NavigationLink("默认支付方式", value: Route.paymentMethods)
                NavigationLink("关于 MOVA", value: Route.about)
            }
            Section {
                Button("重试读取本地数据") { store.retryStorage() }
                Button("退出演示档案") { store.commit { $0.nickname = "" }; router.home() }
                Button("清空演示数据", role: .destructive) { reset = true }
            } footer: { Text("数据仅保存在当前设备。清空后无法恢复，请确认不再需要演示订单与收藏。") }
        }.navigationTitle("设置")
        .confirmationDialog("清空订单、收藏、预约和偏好？", isPresented: $reset, titleVisibility: .visible) { Button("清空所有演示数据", role: .destructive) { store.reset(); router.home() } }
    }
}
struct AboutView: View {
    var body: some View {
        Page {
            VStack(spacing: 14) { Artwork(name: "logo").frame(width: 110, height: 83).clipped(); Text("MOVA").font(.system(size: 38, weight: .black)); ChineseText("寻找你的下一部电影", style: .caption1, color: .secondaryLabel) }.frame(maxWidth: .infinity).padding(.vertical, 30)
            VStack(alignment: .leading, spacing: 14) {
                Heading(title: "把时间留给好电影")
                ChineseText("发现、选择、入场。让每一次观影，少一点犹豫，多一点期待。", style: .subheadline, color: .secondaryLabel)
            }.surface()
            VStack(alignment: .leading, spacing: 14) {
                Heading(title: "原生交互演示 · 0.1.1")
                ChineseText("由 React 原型迁移至 SwiftUI。影片、评分、影院和排片为原型示例数据；模拟支付、预约与票码均不产生真实交易。", style: .footnote, color: .secondaryLabel)
                ChineseText("订单、收藏与偏好保存在当前设备，不跨设备同步。原生应用不会自动导入浏览器中的订单。", style: .footnote, color: .secondaryLabel)
                Text("Design by 颜夕和").font(.caption)
            }.surface()
        }.navigationTitle("关于 MOVA")
    }
}
