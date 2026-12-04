import SwiftUI

struct OrderProgressPanel: View {
    let order: TicketOrder
    @EnvironmentObject private var store: MOVAStore
    @State private var confirmRefund = false
    private var detail: String {
        switch order.delivery {
        case .issuing: return "支付已确认，正在生成电子票，请勿重复支付。"
        case .issued: return "电子票已生成。请核对影院、日期、影厅和座位，提前到场。"
        case .failed: return "演示出票失败，当前没有有效票码。可申请原额退款，完成后恢复优惠券。"
        case .refunding: return "正在模拟原路退回 " + Money.text(order.bill.totalCents) + "，无需重复申请。"
        case .refunded: return "已模拟退回 " + Money.text(order.bill.totalCents) + "。座位已释放，使用过的优惠券已恢复。"
        }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Heading(title: order.progressLabel)
            if [.issuing, .refunding].contains(order.delivery) { ProgressView().tint(Palette.accent) }
            ChineseText(detail, style: .subheadline, color: .secondaryLabel)
            if order.delivery == .failed || BookingJourney.canChange(order, now: Date()) {
                Button("申请退款") { confirmRefund = true }.font(.subheadline.bold())
            }
            if order.hasTicket { Text("取票码：" + order.shortID).font(.headline).textSelection(.enabled); ShareLink(item: "\(order.screening.cinema.name) · \(order.screening.cinema.address)") { Label("分享影院位置", systemImage: "mappin") } }
            InfoNotice(text: "出票、退款与取票码均为本地演示，不产生真实交易。")
        }.frame(maxWidth: .infinity, alignment: .leading).surface()
            .confirmationDialog("确认原额退款 " + Money.text(order.bill.totalCents) + "？", isPresented: $confirmRefund, titleVisibility: .visible) { Button("确认退款", role: .destructive) { store.refund(order.id) } }
    }
}
struct ChangeScreeningView: View {
    let order: TicketOrder
    @EnvironmentObject private var store: MOVAStore
    @Environment(\.dismiss) private var dismiss
    @State private var day = DayKey.upcoming()[1]
    @State private var selected: Screening?
    private var options: [Screening] {
        Catalog.screenings.filter { $0.cinemaID == order.screening.cinemaID && $0.priceCents == order.unitPriceCents && !($0.id == order.screeningID && day == order.day) && ($0.starts(day: day)?.timeIntervalSinceNow ?? 0) >= 3600 && !BookingJourney.available($0, movie: order.movieID, day: day, count: order.seats.count, state: store.snapshot, now: Date()).isEmpty }
    }
    var body: some View {
        Page(maxWidth: 640) {
            InfoNotice(text: "演示改签支持同影院、同票价且开场前至少1小时的场次，保持原人数和优惠，确认后重新分配连座。其他情况请退款后重新购票。")
            Picker("新观影日期", selection: $day) { ForEach(DayKey.upcoming(), id: \.self) { Text(DayKey.label($0)).tag($0) } }.pickerStyle(.menu)
            ForEach(options) { session in
                Button { selected = session } label: { ChineseText(session.time + " · " + session.hall + " · " + session.format + " · 无差价", style: .headline, weight: .semibold).frame(maxWidth: .infinity, alignment: .leading).surface() }.buttonStyle(.plain)
            }
            if options.isEmpty { EmptyMessage(title: "暂无可改签场次", detail: "切换日期，或按规则申请退款后重新购票。") }
        }.navigationTitle("改签场次")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("关闭") { dismiss() } } }
            .confirmationDialog("确认改至 " + (selected?.time ?? "") + "？原座位将释放，新连座会重新分配。", isPresented: Binding(get: { selected != nil }, set: { if !$0 { selected = nil } }), titleVisibility: .visible) {
                Button("确认改签（无差价）") {
                    if let selected { store.changeOrder(order.id, session: selected.id, day: day)
                        if store.snapshot.orders.first(where: { $0.id == order.id })?.screeningID == selected.id && store.snapshot.orders.first(where: { $0.id == order.id })?.day == day { dismiss() }
                    }; selected = nil
                }
            }
    }
}
