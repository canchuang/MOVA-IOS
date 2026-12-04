import SwiftUI
import UIKit

struct HomeBookingShortcuts: View {
    let now: Date
    @EnvironmentObject private var store: MOVAStore
    @EnvironmentObject private var router: Router
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let ticket = DiscoveryGuide.nextTicket(store.snapshot, now: now) {
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("即将观影").font(.caption.bold()).foregroundStyle(Palette.accent)
                        ChineseText(ticket.movie.title, style: .headline, weight: .semibold)
                        ChineseText(DayKey.label(ticket.day) + " · " + ticket.screening.time + " · " + ticket.screening.cinema.name, style: .caption1, color: .secondaryLabel)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                    Button("查看票券") { router.push(.ticket(ticket.id)) }.buttonStyle(.borderedProminent).tint(Palette.accent).fixedSize()
                }.surface().accessibilityIdentifier("home-next-ticket")
            }
            if let pending = DiscoveryGuide.pending(store.snapshot, now: now) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("待支付 · " + BookingEngine.countdown(pending, now: now)).font(.subheadline.bold())
                        ChineseText(pending.movie.title + " · " + Money.text(pending.bill.totalCents), style: .caption1, color: .secondaryLabel)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                    Button("继续支付") { router.showPayment(pending.id) }.buttonStyle(.bordered).tint(Palette.accent).fixedSize()
                }.surface()
            } else if let draft = store.snapshot.draft {
                HStack(spacing: 12) {
                    ChineseText("继续选座 · " + Catalog.movie(draft.movieID).title, style: .subheadline, weight: .semibold)
                    Button("继续") { router.push(.seats) }.buttonStyle(.bordered).tint(Palette.accent).fixedSize()
                }.surface()
            }
            let cinemas = DiscoveryGuide.recentCinemas(store.snapshot)
            if !cinemas.isEmpty {
                Text("最近购票影院").font(.subheadline.bold())
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack { ForEach(cinemas) { cinema in
                        Button(cinema.name) { router.push(.cinema(cinema.id)) }.font(.subheadline).buttonStyle(.bordered).tint(Palette.accent).fixedSize()
                    } }
                }
            }
        }
    }
}
struct CinemaLocationActions: View {
    let cinema: Cinema
    @Environment(\.openURL) private var openURL
    @State private var confirmMap = false
    @State private var notice: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ChineseText(cinema.name, style: .headline, weight: .semibold)
            ChineseText("杭州 · " + cinema.address, style: .subheadline, color: .secondaryLabel)
            TagFlow(spacing: 14) {
                Button { confirmMap = true } label: { Label("地图搜索", systemImage: "location") }
                Button { UIPasteboard.general.string = "杭州 " + cinema.name + " " + cinema.address; notice = "已复制示例影院地址" } label: { Label("复制地址", systemImage: "doc.on.doc") }
                ShareLink(item: "MOVA 示例影院：杭州 · \(cinema.name) · \(cinema.address)") { Label("分享位置", systemImage: "square.and.arrow.up") }
            }.font(.subheadline)
        }
        .confirmationDialog("这是原型示例影院。地图将按名称和地址搜索，结果不代表已核实的位置。", isPresented: $confirmMap, titleVisibility: .visible) {
            Button("打开地图搜索") {
                if let url = DiscoveryGuide.mapSearchURL(cinema: cinema) { openURL(url) { accepted in if !accepted { notice = "无法打开地图，可复制地址后自行搜索。" } } }
            }
        }
        .alert("影院位置", isPresented: Binding(get: { notice != nil }, set: { if !$0 { notice = nil } })) { Button("好") { notice = nil } } message: { Text(notice ?? "") }
    }
}
struct TicketTools: View {
    let order: TicketOrder
    @State private var copied = false
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("示例取票码").font(.caption).foregroundStyle(Palette.muted)
                    Text(order.shortID).font(.title2.monospaced().bold()).textSelection(.enabled).minimumScaleFactor(0.7).lineLimit(1)
                }.frame(maxWidth: .infinity, alignment: .leading)
                Button("复制") { UIPasteboard.general.string = order.shortID; copied = true }.buttonStyle(.bordered).tint(Palette.accent)
            }
            Divider()
            CinemaLocationActions(cinema: order.screening.cinema)
            ChineseText("取票码仅用于演示，不能用于真实入场。", style: .caption1, color: .secondaryLabel)
        }.alert("已复制示例取票码", isPresented: $copied) { Button("好", role: .cancel) { } }
    }
}
