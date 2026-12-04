import SwiftUI

struct GuidedSessionChoices: View {
    let intent: BookingIntent
    let choose: (SessionChoice) -> Void
    let showAll: () -> Void
    @EnvironmentObject private var store: MOVAStore
    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let plans = ScreeningPlanner.choices(for: intent, state: store.snapshot, now: context.date)
            VStack(alignment: .leading, spacing: 16) {
                Heading(title: "场次与连座，一起选好")
                InfoNotice(text: "只推荐符合当前日期、人数、预算和制式的连座方案。相同场次会合并优点，最多展示3个；票价和距离均为本地样例。")
                ForEach(plans) { plan in
                    VStack(alignment: .leading, spacing: 12) {
                        TagFlow { ForEach(plan.benefits, id: \.rawValue) { Tag(title: $0.rawValue) } }
                        ChineseText(plan.screening.cinema.name, style: .headline, weight: .semibold)
                        ChineseText(DayKey.label(intent.day) + " · " + plan.screening.time + " 开场 · " + plan.screening.ends(movie: Catalog.movie(intent.movieID), day: intent.day) + " 散场", style: .subheadline)
                        PriceRow(title: "优惠前单张价 · 服务费0", value: Money.text(plan.screening.priceCents), accent: true)
                        ChineseText(String(format: "示例距离 %.1f公里 · %@ · %@", plan.screening.cinema.distance, plan.screening.format, plan.screening.hall), style: .caption1, color: .secondaryLabel)
                        ChineseText(plan.seats.joined(separator: " · ") + " · " + BookingJourney.reason(plan.seats), style: .caption1, color: .secondaryLabel)
                        ChineseText(plan.explanation, style: .caption1, color: .secondaryLabel)
                        PrimaryButton(title: "选这场并选座") { choose(plan) }
                    }.surface()
                }
                if plans.isEmpty { EmptyMessage(title: "暂时没有合适的连座方案", detail: "试试切换日期、调整人数或预算，也可以查看全部场次后手动选座。") }
                Button("查看全部场次，自行比较") { showAll() }.font(.subheadline)
            }
        }
    }
}
