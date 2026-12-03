import SwiftUI

struct ScreenArc: Shape {
    func path(in rect: CGRect) -> Path { var p = Path(); p.move(to: CGPoint(x: 0, y: rect.maxY)); p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.maxY), control: CGPoint(x: rect.midX, y: -rect.height)); return p }
}
struct SeatsView: View {
    @EnvironmentObject private var store: MOVAStore
    @EnvironmentObject private var router: Router
    @State private var zoomed = true
    @State private var changeSession = false
    private var draft: BookingDraft? { store.snapshot.draft }
    var body: some View {
        Group {
            if let draft {
                let session = Catalog.screening(draft.screeningID)
                let occupied = BookingEngine.occupied(store.snapshot, draft: draft, now: Date())
                Page {
                    VStack(spacing: 12) {
                        ChineseText("\(Catalog.movie(draft.movieID).title) · \(DayKey.label(draft.day))", style: .caption1, color: .secondaryLabel, alignment: .center)
                        Button("\(session.time) · \(session.hall)") { changeSession = true }.font(.subheadline.bold()).padding(.horizontal, 25).padding(.vertical, 10).background(.white, in: Capsule())
                    }.frame(maxWidth: .infinity)
                    TagFlow(spacing: 16) { legend("可选", color: Palette.line); legend("已售", color: .gray.opacity(0.2)); legend("已选", color: Palette.accent); Button { withAnimation { zoomed.toggle() } } label: { Image(systemName: zoomed ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right") }.accessibilityLabel("切换座位图缩放") }
                    ScreenArc().stroke(Palette.line, lineWidth: 2).frame(height: 18).padding(.horizontal, 18).padding(.top, 20)
                    Text("银 幕").font(.caption2).foregroundStyle(Palette.muted).frame(maxWidth: .infinity)
                    GeometryReader { geo in
                        ScrollView(.horizontal, showsIndicators: false) { seatGrid(draft, occupied: occupied).frame(minWidth: geo.size.width) }
                    }.frame(height: zoomed ? 450 : 300)
                    VStack(spacing: 14) {
                        Text("好位置，一键找到").font(.subheadline).foregroundStyle(Palette.muted)
                        TagFlow { ForEach(1...4, id: \.self) { count in
                            Button("\(count)人\(count > 1 ? "连座" : "")") {
                                let seats = BookingEngine.recommend(count: count, occupied: occupied)
                                if seats.isEmpty { store.message = "当前没有符合条件的连座，请手动选座或更换场次。" } else { store.setSeats(seats); zoomed = true }
                            }.font(.caption).fixedSize().padding(.horizontal, 12).padding(.vertical, 10).background(.white, in: Capsule())
                        } }
                        ChineseText("每单最多4张 · 已选座位可再次点击取消", style: .caption2, color: .secondaryLabel, alignment: .center)
                    }.frame(maxWidth: .infinity)
                }
                .navigationTitle(session.cinema.name).navigationBarTitleDisplayMode(.inline)
                .bottomAction {
                    VStack(spacing: 14) {
                        AdaptiveRow(threshold: 340) {
                            VStack(alignment: .leading, spacing: 4) { Text("已选").font(.caption).foregroundStyle(Palette.muted); ChineseText(draft.seats.isEmpty ? "请选择座位" : draft.seats.joined(separator: ", "), style: .title3, weight: .semibold).accessibilityIdentifier("selectedSeats") }
                            Text(Money.text(session.priceCents * draft.seats.count)).font(.title2.bold()).foregroundStyle(Palette.accent)
                        }
                        PrimaryButton(title: "继续", disabled: draft.seats.isEmpty) { store.autoCoupon(); router.push(.checkout) }
                    }
                }
                .confirmationDialog("更换场次会清空已选座位", isPresented: $changeSession) {
                    ForEach(Catalog.screenings.filter { $0.cinemaID == session.cinemaID }) { item in
                        Button("\(item.time) · \(item.hall) · \(item.format)") { store.start(movie: draft.movieID, screening: item.id, day: draft.day) }
                    }
                }
            } else { EmptyMessage(title: "请先选择场次", detail: "从电影或影院页面选择观影计划。") }
        }.background(Palette.background)
    }
    private func legend(_ text: String, color: Color) -> some View { HStack(spacing: 4) { Circle().fill(color).frame(width: 10, height: 10); Text(text).font(.caption2).foregroundStyle(Palette.muted) } }
    private func seatGrid(_ draft: BookingDraft, occupied: Set<String>) -> some View {
        let size: CGFloat = zoomed ? 44 : 26
        return VStack(spacing: 8) {
            ForEach(0..<8, id: \.self) { row in
                HStack(spacing: 5) {
                    Text(String(UnicodeScalar(65 + row)!)).font(.caption2).foregroundStyle(Palette.muted).frame(width: 15)
                    ForEach(1...8, id: \.self) { col in
                        let seat = String(UnicodeScalar(65 + row)!) + "\(col)"
                        let selected = draft.seats.contains(seat)
                        let sold = occupied.contains(seat)
                        Button { store.toggleSeat(seat) } label: {
                            Group { if sold { Image(systemName: "xmark").font(.system(size: 12)) } else { Text("\(col)").font(.caption.bold()) } }
                            .frame(width: size, height: size)
                            .foregroundStyle(selected ? .white : Palette.muted)
                            .background(selected ? Palette.accent : Palette.line.opacity(sold ? 0.35 : 0.8), in: RoundedRectangle(cornerRadius: zoomed ? 8 : 13))
                            .overlay(RoundedRectangle(cornerRadius: zoomed ? 8 : 13).strokeBorder(row >= 3 && row <= 5 && col >= 3 && col <= 6 ? Palette.accent.opacity(0.45) : .clear, style: StrokeStyle(lineWidth: 1, dash: [3, 3])))
                        }.buttonStyle(.plain).disabled(sold).padding(.leading, col == 5 ? 10 : 0)
                            .accessibilityLabel("\(seat) \(sold ? "已售" : selected ? "已选" : "可选")")
                            .accessibilityIdentifier("seat-\(seat)")
                            .accessibilityAddTraits(selected ? [.isSelected] : [])
                    }
                }
            }
        }.padding(.top, 22).padding(.horizontal, 5)
        .simultaneousGesture(MagnificationGesture().onEnded { value in zoomed = value > 1 })
    }
}
struct BookingSummary: View {
    let movieID: String
    let screeningID: String
    let day: String
    let seats: [String]
    var body: some View {
        let movie = Catalog.movie(movieID)
        let session = Catalog.screening(screeningID)
        HStack(spacing: 14) {
            Poster(movie: movie).frame(width: 64)
            VStack(alignment: .leading, spacing: 7) {
                ChineseText(movie.title, style: .headline, weight: .semibold)
                ChineseText(session.cinema.name + " · " + session.hall, style: .caption1, color: .secondaryLabel)
                ChineseText(DayKey.label(day) + " · " + session.time + " · " + session.format, style: .caption1, color: .secondaryLabel)
                Text(seats.joined(separator: " · ")).font(.subheadline.bold())
            }.frame(maxWidth: .infinity, alignment: .leading)
        }.surface()
    }
}
struct CheckoutView: View {
    @EnvironmentObject private var store: MOVAStore
    @EnvironmentObject private var router: Router
    var body: some View {
        Group {
            if let draft = store.snapshot.draft {
                let screening = Catalog.screening(draft.screeningID)
                let coupon = Catalog.coupons.first { $0.id == draft.couponID && !store.snapshot.usedCoupons.contains($0.id) }
                let bill = BookingEngine.bill(priceCents: screening.priceCents, count: draft.seats.count, coupon: coupon)
                Page(maxWidth: 640) {
                    BookingSummary(movieID: draft.movieID, screeningID: draft.screeningID, day: draft.day, seats: draft.seats)
                    BillView(bill: bill, count: draft.seats.count)
                    Heading(title: "优惠券")
                    ForEach(Catalog.coupons) { item in
                        let used = store.snapshot.usedCoupons.contains(item.id)
                        let eligible = !used && bill.subtotalCents >= item.minimumCents
                        Button { store.chooseCoupon(item.id) } label: { CouponCard(coupon: item, used: used, selected: item.id == draft.couponID) }.buttonStyle(.plain).disabled(!eligible).opacity(eligible ? 1 : 0.4)
                    }
                    Button { store.chooseCoupon(nil) } label: { HStack { Image(systemName: draft.couponID == nil ? "largecircle.fill.circle" : "circle"); Text("不使用优惠券"); Spacer() }.font(.subheadline).surface() }.buttonStyle(.plain)
                    if store.snapshot.nickname.isEmpty {
                        Button { router.sheet = .profile } label: { Label("填写影迷昵称后继续下单", systemImage: "person.crop.circle").frame(maxWidth: .infinity).surface() }
                    }
                    VStack(alignment: .leading, spacing: 7) { Text("购票须知").font(.subheadline.bold()); ChineseText("1. 本次为交互演示，不会产生真实扣款。\n2. 订单保留10分钟，过期释放座位。\n3. 支付完成后可在我的订单查看演示电子票。", style: .caption1, color: .secondaryLabel) }
                }
                .bottomAction { PrimaryButton(title: "支付 \(Money.text(bill.totalCents))", disabled: draft.seats.isEmpty) {
                    guard !store.snapshot.nickname.isEmpty else { router.sheet = .profile; return }
                    if let id = store.createOrder() { router.showPayment(id) }
                } }
            } else { EmptyMessage(title: "当前没有待确认的选座", detail: "如果已经下单，请到我的订单继续支付。") }
        }.navigationTitle("确认订单").navigationBarTitleDisplayMode(.inline).background(Palette.background)
    }
}
struct BillView: View {
    let bill: Bill
    let count: Int
    var body: some View {
        VStack(spacing: 12) {
            PriceRow(title: "电影票 × \(count)", value: Money.text(bill.subtotalCents))
            PriceRow(title: "服务费", value: "免费")
            PriceRow(title: "优惠券", value: "−" + Money.text(bill.discountCents), accent: true)
            Divider()
            HStack { Text("合计").font(.headline); Spacer(); Text(Money.text(bill.totalCents)).font(.title3.bold()) }
        }.surface()
    }
}
struct CouponCard: View {
    let coupon: Coupon
    var used = false
    var selected = false
    var body: some View {
        AdaptiveRow(threshold: 360) {
            Text(Money.text(coupon.valueCents)).font(.title.bold()).foregroundStyle(Palette.accent).frame(minWidth: 70)
            VStack(alignment: .leading, spacing: 6) { ChineseText(coupon.title, style: .subheadline, weight: .semibold); ChineseText("满\(Money.text(coupon.minimumCents))可用 · \(used ? "已使用" : "可使用")", style: .caption1, color: .secondaryLabel) }.frame(maxWidth: .infinity, alignment: .leading)
            if selected { Image(systemName: "largecircle.fill.circle").foregroundStyle(Palette.accent) }
        }.surface().overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(selected ? Palette.accent : .clear))
    }
}
