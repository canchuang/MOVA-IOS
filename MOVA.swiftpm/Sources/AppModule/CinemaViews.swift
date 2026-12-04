import SwiftUI

struct CinemaCard: View {
    let cinema: Cinema
    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 10) {
                ChineseText(cinema.name, style: .headline, weight: .semibold)
                ChineseText(cinema.address + " · " + cinema.district, style: .caption1, color: .secondaryLabel)
                TagFlow { ForEach(cinema.tags, id: \.self) { Tag(title: $0) } }
                Label(String(format: "%.1f公里", cinema.distance), systemImage: "mappin").font(.caption2).foregroundStyle(Palette.muted)
            }.frame(maxWidth: .infinity, alignment: .leading)
            VStack { Text(Money.text(cinema.priceCents)).font(.title3.bold()).foregroundStyle(Palette.accent).fixedSize(); Text("起").font(.caption2).foregroundStyle(Palette.muted) }
        }.frame(maxWidth: .infinity, alignment: .leading).surface()
    }
}
struct CinemasView: View {
    @EnvironmentObject private var store: MOVAStore
    @EnvironmentObject private var router: Router
    @State private var sort = "距离最近"
    @State private var district = "全城"
    private var cinemas: [Cinema] {
        Catalog.cinemas.filter { district == "全城" || $0.district == district }.sorted { sort == "价格最低" ? $0.priceCents < $1.priceCents : $0.distance < $1.distance }
    }
    var body: some View {
        Page {
            Button { router.sheet = .city } label: { Label(store.snapshot.preferences.city, systemImage: "mappin.circle") }.font(.subheadline.bold())
            VStack(alignment: .leading, spacing: 10) { ChineseText("一场好电影，从这里开始", style: .caption1, color: .secondaryLabel); ChineseText("找到你的理想影厅。", style: .largeTitle, weight: .bold) }
            HStack {
                Picker("区域", selection: $district) { ForEach(["全城", "滨江区", "西湖区", "上城区"], id: \.self) { Text($0) } }
                Spacer()
                Picker("排序", selection: $sort) { Text("距离最近"); Text("价格最低") }
            }.pickerStyle(.menu).font(.subheadline).surface()
            ForEach(cinemas) { cinema in NavigationLink(value: Route.cinema(cinema.id)) { CinemaCard(cinema: cinema) }.buttonStyle(.plain) }
            InfoNotice(text: "当前为杭州示例影院，距离和地址不用于真实导航。")
        }
    }
}
struct CinemaDetail: View {
    let cinemaID: String
    @EnvironmentObject private var router: Router
    private var cinema: Cinema { Catalog.cinema(cinemaID) }
    var body: some View {
        Page {
            VStack(alignment: .leading, spacing: 15) {
                Image(systemName: "building.2.crop.circle.fill").font(.system(size: 58, weight: .ultraLight)).foregroundStyle(Palette.accent)
                Heading(title: cinema.name)
                ChineseText(cinema.address + " · " + cinema.district, style: .subheadline, color: .secondaryLabel)
                TagFlow { ForEach(cinema.tags, id: \.self) { Tag(title: $0) } }
                Button { router.sheet = .address(cinemaID) } label: { Label("查看位置", systemImage: "location") }
            }.frame(maxWidth: .infinity, alignment: .leading).surface()
            Heading(title: "正在放映")
            ForEach(Catalog.movies.filter { !$0.comingSoon }) { movie in
                HStack(spacing: 18) {
                    Poster(movie: movie).frame(width: 78)
                    VStack(alignment: .leading, spacing: 9) { ChineseText(movie.title, style: .headline, weight: .semibold); ChineseText("\(movie.duration)分钟 · \(movie.genre)", style: .caption1, color: .secondaryLabel); NavigationLink("选择场次", value: Route.sessions(movie.id, cinemaID)).font(.subheadline.bold()) }
                    Spacer(minLength: 0)
                }.surface()
            }
        }.navigationTitle(cinema.name).navigationBarTitleDisplayMode(.inline)
    }
}
struct AddressView: View {
    let cinema: Cinema
    var body: some View {
        Page {
            Image(systemName: "mappin.and.ellipse").font(.system(size: 72, weight: .ultraLight)).foregroundStyle(Palette.accent).frame(maxWidth: .infinity).padding(30)
            Heading(title: cinema.name)
            CinemaLocationActions(cinema: cinema).surface()
            InfoNotice(text: "这是影院位置示意，不是实时地图或真实导航。")
        }.navigationTitle("影院位置")
    }
}
struct SessionsView: View {
    let movieID: String
    var cinemaID: String?
    @EnvironmentObject private var store: MOVAStore
    @EnvironmentObject private var router: Router
    @State private var day = DayKey.string(Date())
    @State private var format = "全部"
    @State private var sort = "时间"
    @State private var grouped = false
    @State private var count = 2
    @State private var budget = 100
    @State private var period = "全天"
    @State private var connectedOnly = false
    @State private var guided = true
    @State private var pendingChoice: SessionChoice?
    private var intent: BookingIntent { BookingIntent(movieID: movieID, day: day, count: count, budgetCents: budget * 100, earliestHour: period == "全天" ? 0 : 18, format: format, cinemaID: cinemaID) }
    private func choose(_ choice: SessionChoice) {
        if let old = store.snapshot.draft, old != choice.draft { pendingChoice = choice }
        else { openChoice(choice) }
    }
    private func openChoice(_ choice: SessionChoice) {
        if store.selectChoice(choice) { router.push(.seats) }
    }
    private func groups(_ session: Screening) -> [[String]] { BookingJourney.available(session, movie: movieID, day: day, count: count, state: store.snapshot, now: Date()) }
    private var screenings: [Screening] {
        Catalog.screenings.filter { (cinemaID == nil || $0.cinemaID == cinemaID) && (format == "全部" || $0.format == format) && $0.priceCents <= budget * 100 &&
            (period == "全天" || (Int($0.time.prefix(2)) ?? 0) >= 18) && ($0.starts(day: day) ?? .distantPast) > Date() &&
            (!connectedOnly || !groups($0).isEmpty) }.sorted {
            if sort == "价格" { return $0.priceCents == $1.priceCents ? $0.time < $1.time : $0.priceCents < $1.priceCents }
            if sort == "距离" { return $0.cinema.distance == $1.cinema.distance ? $0.time < $1.time : $0.cinema.distance < $1.cinema.distance }
            return $0.time < $1.time
        }
    }
    var body: some View {
        Page {
            Picker("选择方式", selection: $guided) { Text("帮我选").tag(true); Text("全部场次").tag(false) }.pickerStyle(.segmented)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack { ForEach(DayKey.upcoming(), id: \.self) { value in
                    Button { day = value } label: { Text(DayKey.label(value)).font(.caption).padding(12).background(day == value ? Palette.accent.opacity(0.12) : .white, in: Capsule()).foregroundStyle(day == value ? Palette.accent : .primary) }.buttonStyle(.plain)
                } }
            }
            HStack {
                Picker("排序", selection: $sort) { ForEach(["时间", "价格", "距离"], id: \.self) { Text($0) } }
                Spacer()
                Picker("制式", selection: $format) { ForEach(["全部", "2D", "3D", "IMAX"], id: \.self) { Text($0) } }
            }.surface()
            VStack(alignment: .leading, spacing: 12) {
                Stepper("观影人数：\(count)人", value: $count, in: 1...4)
                Stepper("每张预算：\(Money.text(budget * 100))以内", value: $budget, in: 30...150, step: 10)
                Picker("时段", selection: $period) { Text("全天").tag("全天"); Text("18点以后").tag("18点以后") }.pickerStyle(.segmented)
                if !guided { Toggle("只看有\(count)人连座的场次", isOn: $connectedOnly) }
                else { Text("按\(count)人连座生成方案").font(.caption).foregroundStyle(Palette.muted) }
                InfoNotice(text: "预算按优惠前单张票价筛选，服务费为0。进入后预选推荐连座，可调整；余座依据本地订单计算。")
            }.font(.subheadline).surface()
            if guided {
                GuidedSessionChoices(intent: intent, choose: choose) { guided = false; connectedOnly = false }
                if day == DayKey.string(Date()) { Button("试试明天的场次") { day = DayKey.upcoming()[1] } }
            } else {
            HStack { Text("共\(screenings.count)场").font(.caption).foregroundStyle(Palette.muted); Spacer(); Button(grouped ? "按时间" : "按影院") { grouped.toggle() }.font(.subheadline) }
            if screenings.isEmpty { EmptyMessage(title: "暂无符合条件的场次", detail: "试试放宽预算、关闭连座筛选或切换日期。"); Button("重置筛选") { format = "全部"; period = "全天"; budget = 100; connectedOnly = false } }
            if grouped {
                ForEach(Catalog.cinemas.filter { cinema in screenings.contains { $0.cinemaID == cinema.id } }.sorted { $0.distance < $1.distance }) { cinema in
                    VStack(alignment: .leading, spacing: 12) {
                        ChineseText(cinema.name, style: .headline, weight: .semibold); ChineseText(cinema.address, style: .caption1, color: .secondaryLabel)
                        ForEach(screenings.filter { $0.cinemaID == cinema.id }) { screening in row(screening) }
                    }.surface()
                }
            } else { ForEach(screenings) { screening in row(screening).surface() } }
            }
            InfoNotice(text: "示例排片用于体验流程，不代表影院真实售票情况。")
        }
        .confirmationDialog("替换尚未完成的选座？新方案为 " + (pendingChoice.map { $0.screening.cinema.name + " · " + DayKey.label($0.intent.day) + " · " + $0.screening.time } ?? ""), isPresented: Binding(get: { pendingChoice != nil }, set: { if !$0 { pendingChoice = nil } }), titleVisibility: .visible, presenting: pendingChoice) { choice in
            Button("确认替换并选座") { openChoice(choice); pendingChoice = nil }
        }
    }
    private func row(_ session: Screening) -> some View {
        Button {
            store.start(movie: movieID, screening: session.id, day: day)
            if store.snapshot.draft?.screeningID == session.id && store.snapshot.draft?.day == day { if let seats = groups(session).first { store.setSeats(seats) }; router.push(.seats) }
        } label: {
            VStack(alignment: .leading, spacing: 12) {
            AdaptiveRow(threshold: 340) {
                Text(session.time).font(.title3.bold()).monospacedDigit().fixedSize()
                VStack(alignment: .leading, spacing: 7) { ChineseText(session.cinema.name, style: .subheadline, weight: .semibold); ChineseText("英语 · \(session.format) · \(session.hall)", style: .caption1, color: .secondaryLabel) }.frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: .trailing, spacing: 7) { Text(Money.text(session.priceCents)).font(.headline).foregroundStyle(Palette.accent).fixedSize(); Text(String(format: "%.1f公里", session.cinema.distance)).font(.caption2).foregroundStyle(Palette.muted) }
            }
                ChineseText("预计 " + session.ends(movie: Catalog.movie(movieID), day: day) + " 散场 · " + (groups(session).isEmpty ? "暂无\(count)人连座" : "有\(count)人连座") + " · 单张票价含服务费", style: .caption1, color: .secondaryLabel)
                ChineseText(session.policy, style: .caption1, color: .secondaryLabel)
            }.padding(.vertical, 5).contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
}
