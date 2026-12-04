import SwiftUI

struct PaymentMethodRow: View {
    let method: PaymentMethod
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                ZStack { RoundedRectangle(cornerRadius: 9).fill(method == .wechat ? Color.green : method == .alipay ? .blue : Palette.line).frame(width: 34, height: 34); if method == .alipay { Text("支").font(.title3.bold()).foregroundStyle(.white) } else { Image(systemName: method.symbol).foregroundStyle(method == .card ? Color.primary : .white) } }
                VStack(alignment: .leading, spacing: 4) { ChineseText(method.rawValue, style: .headline, weight: .semibold); if method == .wechat { Text("推荐").font(.caption2).foregroundStyle(Palette.muted) } }
                Spacer(); Image(systemName: selected ? "largecircle.fill.circle" : "circle").foregroundStyle(selected ? Palette.accent : Palette.muted)
            }.surface().overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(selected ? Palette.accent : .clear))
        }.buttonStyle(.plain).accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}
struct PaymentView: View {
    let orderID: UUID
    @EnvironmentObject private var store: MOVAStore
    @EnvironmentObject private var router: Router
    @State private var method: PaymentMethod = .wechat
    @State private var busy = false
    @State private var simulation = "正常出票"
    private var order: TicketOrder? { store.snapshot.orders.first { $0.id == orderID } }
    var body: some View {
        Group {
            if let order, order.status == .pending {
                Page(maxWidth: 640) {
                    VStack(spacing: 14) {
                        Text("合计").font(.subheadline).foregroundStyle(Palette.muted)
                        Text(Money.text(order.bill.totalCents)).font(.system(size: 46, weight: .bold)).accessibilityIdentifier("paymentTotal")
                        ChineseText(order.movie.title + " · " + order.seats.joined(separator: ", "), style: .caption1, color: .secondaryLabel, alignment: .center).frame(maxWidth: .infinity).padding(13).background(Palette.line.opacity(0.6), in: Capsule())
                    }.padding(.vertical, 15)
                    Heading(title: "支付方式")
                    ForEach(PaymentMethod.allCases) { item in PaymentMethodRow(method: item, selected: method == item) { method = item } }
                    if let id = order.couponID, store.snapshot.usedCoupons.contains(id) {
                        VStack(alignment: .leading, spacing: 12) {
                            InfoNotice(text: "这张优惠券已用于其他订单。请移除优惠券，核对更新金额后再支付。")
                            Button("移除已使用优惠券并更新金额") { store.removeCoupon(orderID) }.font(.subheadline.bold())
                        }.surface()
                    }
                    Text("MOVA").font(.subheadline.bold()).foregroundStyle(Palette.muted).frame(maxWidth: .infinity).padding(.top, 45)
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        Text("支付剩余时间 " + BookingEngine.countdown(order, now: context.date)).font(.caption).foregroundStyle(Palette.accent).padding(.horizontal, 22).padding(.vertical, 8).background(Palette.accent.opacity(0.08), in: Capsule()).frame(maxWidth: .infinity)
                    }
                    InfoNotice(text: order.screening.policy)
                    DisclosureGroup("演示异常流程") {
                        Picker("模拟结果", selection: $simulation) { ForEach(["正常出票", "支付失败", "出票失败"], id: \.self) { Text($0) } }.pickerStyle(.menu)
                    }.font(.footnote)
                    InfoNotice(text: "演示支付，不会扣款，也无需输入付款密码。")
                }
                .bottomAction { PrimaryButton(title: busy ? "正在确认…" : "支付 \(Money.text(order.bill.totalCents))", disabled: busy || (order.couponID.map { store.snapshot.usedCoupons.contains($0) } ?? false)) { busy = true } }
            } else if let order, order.status == .paid {
                Page(maxWidth: 640) { OrderProgressPanel(order: order); PrimaryButton(title: "查看订单进度") { router.push(.order(orderID)) } }
            } else {
                Page(maxWidth: 640) { EmptyMessage(title: "订单已关闭", detail: "支付超时或订单取消，座位已释放。"); PrimaryButton(title: "重新选择电影") { router.home() } }
            }
        }
        .navigationTitle("支付").navigationBarTitleDisplayMode(.inline).background(Palette.background)
        .onAppear { method = store.snapshot.preferences.payment; store.refresh() }
        .task(id: busy) {
            guard busy else { return }
            do { try await Task.sleep(nanoseconds: 650_000_000) } catch { return }
            if simulation == "支付失败" { store.message = "模拟支付未完成，未扣款。座位仍在保留时间内，可以重新支付。" }
            else if store.pay(orderID, method: method, issueFailure: simulation == "出票失败") { router.path = [.orders, .success(orderID)] }
            busy = false
        }
        .onDisappear { busy = false }
    }
}
struct TicketPaper: View {
    let order: TicketOrder
    var body: some View {
        VStack(alignment: .leading, spacing: 17) {
            ChineseText(order.movie.title, style: .title3, weight: .bold, alignment: .center)
            field("影院", order.screening.cinema.name)
            AdaptiveRow(threshold: 540) { field("日期", DayKey.label(order.day)); field("时间", order.screening.time) }
            VStack(alignment: .leading, spacing: 5) { Text(order.screening.hall + " · 座位").font(.caption).foregroundStyle(Palette.muted); Text(order.seats.joined(separator: " · ")).font(.headline).foregroundStyle(Palette.accent) }
            Rectangle().fill(Palette.line).frame(height: 1).padding(.horizontal, -26)
            VStack(spacing: 9) {
                Text("电子票 · 交互演示").font(.caption2).foregroundStyle(Palette.muted)
                Barcode(seed: order.id.uuidString).frame(height: 52).accessibilityLabel("演示条码，不能用于真实入场")
                Text("MOVA · " + order.shortID).font(.caption2).lineLimit(1).minimumScaleFactor(0.85).foregroundStyle(Palette.muted)
            }.frame(maxWidth: .infinity)
        }.padding(26).background(.white, in: RoundedRectangle(cornerRadius: 26))
        .shadow(color: .black.opacity(0.18), radius: 18, y: 13).padding(.horizontal, 20)
    }
    private func field(_ title: String, _ value: String) -> some View { VStack(alignment: .leading, spacing: 5) { Text(title).font(.caption).foregroundStyle(Palette.muted); ChineseText(value, style: .subheadline, weight: .semibold) } }
}
struct Barcode: View {
    let seed: String
    var body: some View {
        Canvas { context, size in
            let bytes = Array(seed.utf8)
            guard !bytes.isEmpty else { return }
            var x: CGFloat = 0
            for i in 0..<70 {
                let width = CGFloat(Int(bytes[i % bytes.count]) % 3 + 1)
                if i % 2 == 0 { context.fill(Path(CGRect(x: x, y: 0, width: width, height: size.height)), with: .color(.black)) }
                x += width
                if x >= size.width { break }
            }
        }
    }
}
struct TicketView: View {
    let orderID: UUID
    var success = false
    @EnvironmentObject private var store: MOVAStore
    @EnvironmentObject private var router: Router
    var body: some View {
        Page(maxWidth: 640) {
            if let order = store.snapshot.orders.first(where: { $0.id == orderID }), order.hasTicket {
                if success {
                    VStack(spacing: 17) {
                        Image(systemName: "checkmark").font(.system(size: 37, weight: .light)).foregroundStyle(Palette.accent).frame(width: 75, height: 75).background(Palette.accent.opacity(0.08), in: Circle()).overlay(Circle().strokeBorder(Palette.accent.opacity(0.5))).shadow(color: Palette.accent.opacity(0.3), radius: 25)
                        Text("支付成功").font(.title.bold()).accessibilityIdentifier("paymentSuccess")
                        ChineseText("祝你观影愉快——电子票已就绪", style: .subheadline, color: .secondaryLabel, alignment: .center)
                    }.frame(maxWidth: .infinity).padding(.vertical, 14)
                }
                TicketPaper(order: order).padding(.bottom, 20)
                TicketTools(order: order).surface()
                PrimaryButton(title: success ? "查看票券" : "查看订单详情") { router.push(success ? .ticket(orderID) : .order(orderID)) }
                if success { Button("查询订单进度") { router.push(.order(orderID)) }.frame(maxWidth: .infinity).surface() }
                Button("返回首页") { router.home() }.frame(maxWidth: .infinity)
                InfoNotice(text: "本票为交互演示，不能用于真实入场。")
            } else if let order = store.snapshot.orders.first(where: { $0.id == orderID }), order.status == .paid {
                OrderProgressPanel(order: order)
                Button("查看订单详情") { router.push(.order(orderID)) }
            } else { EmptyMessage(title: "票券暂不可用", detail: "完成支付后即可查看演示电子票。") }
        }.navigationTitle(success ? "支付成功" : "电子票").navigationBarTitleDisplayMode(.inline)
    }
}
struct OrderCard: View {
    let order: TicketOrder
    @EnvironmentObject private var store: MOVAStore
    @EnvironmentObject private var router: Router
    @State private var cancel = false
    var body: some View {
        VStack(spacing: 16) {
            HStack { ChineseText(order.screening.cinema.name, style: .caption1, weight: .semibold); Spacer(); Text(order.progressLabel).font(.caption).foregroundStyle(order.status == .paid ? .green : Palette.accent).fixedSize() }
            Button { router.push(.order(order.id)) } label: {
                HStack(spacing: 14) {
                    Poster(movie: order.movie).frame(width: 50)
                    VStack(alignment: .leading, spacing: 7) { ChineseText(order.movie.title, style: .subheadline, weight: .semibold); ChineseText(DayKey.label(order.day) + " · " + order.screening.time, style: .caption1, color: .secondaryLabel); Text(order.seats.joined(separator: " · ")).font(.caption).foregroundStyle(Palette.muted) }.frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.right").font(.caption).foregroundStyle(Palette.muted)
                }
            }.buttonStyle(.plain)
            Divider()
            AdaptiveRow(threshold: 400) {
                Text("合计 " + Money.text(order.bill.totalCents)).font(.subheadline.bold()).fixedSize()
                if order.status == .pending {
                    Button("取消") { cancel = true }.font(.caption)
                    Button("去支付") { router.showPayment(order.id) }.font(.subheadline.bold()).padding(.horizontal, 15).padding(.vertical, 8).background(Palette.accent.opacity(0.1), in: Capsule())
                } else if order.status == .paid { Button(order.hasTicket ? "查看票券" : "查看进度") { router.push(order.hasTicket ? .ticket(order.id) : .order(order.id)) }.font(.subheadline) }
                else { NavigationLink("重新购票", value: Route.sessions(order.movieID, nil)).font(.subheadline) }
            }
        }.surface()
        .confirmationDialog("取消订单会释放座位", isPresented: $cancel) { Button("取消订单", role: .destructive) { store.cancel(order.id) } }
    }
}
struct OrdersView: View {
    @EnvironmentObject private var store: MOVAStore
    @State private var filter = "全部"
    private var orders: [TicketOrder] { store.snapshot.orders.filter {
        filter == "全部" || $0.progressLabel == filter || (filter == "处理中" && $0.status == .paid && $0.delivery == .issuing) ||
        (filter == "售后" && $0.status == .paid && [.failed, .refunding, .refunded].contains($0.delivery)) ||
        (filter == "已关闭" && [.expired, .cancelled].contains($0.status))
    } }
    var body: some View {
        Page(maxWidth: 640) {
            Picker("订单状态", selection: $filter) { ForEach(["全部", "待支付", "待观影", "处理中", "售后", "已关闭"], id: \.self) { Text($0) } }.pickerStyle(.menu)
            if orders.isEmpty { EmptyMessage(title: "暂无订单", detail: "从一部好电影，开启下一次观影。") }
            ForEach(orders) { order in OrderCard(order: order) }
        }.navigationTitle("我的订单").navigationBarTitleDisplayMode(.inline)
    }
}
struct OrderDetail: View {
    let orderID: UUID
    @EnvironmentObject private var store: MOVAStore
    @EnvironmentObject private var router: Router
    @State private var cancel = false
    @State private var change = false
    private var order: TicketOrder? { store.snapshot.orders.first { $0.id == orderID } }
    var body: some View {
        Page(maxWidth: 640) {
            if let order {
                VStack(spacing: 12) {
                    Image(systemName: order.status == .paid ? "checkmark.circle" : "clock").font(.largeTitle).foregroundStyle(Palette.accent)
                    Heading(title: order.progressLabel)
                    if order.status == .pending { Text("请在 " + BookingEngine.countdown(order, now: Date()) + " 内支付").font(.subheadline).foregroundStyle(Palette.muted) }
                }.frame(maxWidth: .infinity).padding(15)
                BookingSummary(movieID: order.movieID, screeningID: order.screeningID, day: order.day, seats: order.seats)
                BillView(bill: order.bill, count: order.seats.count)
                VStack(alignment: .leading, spacing: 14) {
                    Heading(title: "订单进度")
                    Label("订单已创建", systemImage: "checkmark.circle.fill")
                    Label(order.status == .paid ? "支付完成" : "等待支付", systemImage: order.status == .paid ? "checkmark.circle.fill" : "circle")
                    Label(order.hasTicket ? "电子票已生成" : order.status == .paid ? order.progressLabel : "等待出票", systemImage: order.hasTicket ? "checkmark.circle.fill" : "circle")
                    if order.status == .paid { ChineseText("支付方式：" + order.payment.rawValue, style: .caption1, color: .secondaryLabel) }
                    Text("订单编号：" + order.id.uuidString).font(.caption2).foregroundStyle(Palette.muted).textSelection(.enabled)
                }.font(.subheadline).surface()
                if order.status == .paid { OrderProgressPanel(order: order) }
                if BookingJourney.canChange(order, now: Date()) { Button("改签同影院等价场次") { change = true }.frame(maxWidth: .infinity).surface() }
                InfoNotice(text: order.screening.policy)
                if order.status == .pending { Button("取消订单", role: .destructive) { cancel = true }.frame(maxWidth: .infinity) }
            } else { EmptyMessage(title: "未找到订单", detail: "请返回订单列表查看。") }
        }
        .navigationTitle("订单详情").navigationBarTitleDisplayMode(.inline)
        .bottomAction {
            if let order {
                if order.hasTicket { PrimaryButton(title: "查看电子票") { router.push(.ticket(orderID)) } }
                else if order.status == .pending { PrimaryButton(title: "继续支付") { router.showPayment(orderID) } }
                else if order.status != .paid || order.delivery == .refunded { PrimaryButton(title: "重新购票") { router.push(.sessions(order.movieID, nil)) } }
            }
        }
        .sheet(isPresented: $change) { NavigationStack { if let order { ChangeScreeningView(order: order) } } }
        .confirmationDialog("取消订单？", isPresented: $cancel) { Button("取消订单", role: .destructive) { store.cancel(orderID) } }
    }
}
