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
            Text(cinema.address + " · " + cinema.district).textSelection(.enabled)
            ChineseText(cinema.tags.joined(separator: " · "), style: .subheadline, color: .secondaryLabel)
            ShareLink(item: "\(cinema.name)：\(cinema.address) · \(cinema.district)") { Label("分享影院地址", systemImage: "square.and.arrow.up") }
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
    private var screenings: [Screening] {
        Catalog.screenings.filter { (cinemaID == nil || $0.cinemaID == cinemaID) && (format == "全部" || $0.format == format) }.sorted {
            if sort == "价格" { return $0.priceCents == $1.priceCents ? $0.time < $1.time : $0.priceCents < $1.priceCents }
            if sort == "距离" { return $0.cinema.distance == $1.cinema.distance ? $0.time < $1.time : $0.cinema.distance < $1.cinema.distance }
            return $0.time < $1.time
        }
    }
    var body: some View {
        Page {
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
            HStack { Text("共\(screenings.count)场").font(.caption).foregroundStyle(Palette.muted); Spacer(); Button(grouped ? "按时间" : "按影院") { grouped.toggle() }.font(.subheadline) }
            if screenings.isEmpty { EmptyMessage(title: "暂无符合条件的场次", detail: "试试其他制式或日期。") }
            if grouped {
                ForEach(Catalog.cinemas.filter { cinema in screenings.contains { $0.cinemaID == cinema.id } }.sorted { $0.distance < $1.distance }) { cinema in
                    VStack(alignment: .leading, spacing: 12) {
                        ChineseText(cinema.name, style: .headline, weight: .semibold); ChineseText(cinema.address, style: .caption1, color: .secondaryLabel)
                        ForEach(screenings.filter { $0.cinemaID == cinema.id }) { screening in row(screening) }
                    }.surface()
                }
            } else { ForEach(screenings) { screening in row(screening).surface() } }
            InfoNotice(text: "示例排片用于体验流程，不代表影院真实售票情况。")
        }.navigationTitle(Catalog.movie(movieID).title).navigationBarTitleDisplayMode(.inline)
    }
    private func row(_ session: Screening) -> some View {
        Button {
            store.start(movie: movieID, screening: session.id, day: day)
            if store.snapshot.draft?.screeningID == session.id { router.push(.seats) }
        } label: {
            AdaptiveRow(threshold: 340) {
                Text(session.time).font(.title3.bold()).monospacedDigit().fixedSize()
                VStack(alignment: .leading, spacing: 7) { ChineseText(session.cinema.name, style: .subheadline, weight: .semibold); ChineseText("英语 · \(session.format) · \(session.hall)", style: .caption1, color: .secondaryLabel) }.frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: .trailing, spacing: 7) { Text(Money.text(session.priceCents)).font(.headline).foregroundStyle(Palette.accent).fixedSize(); Text(String(format: "%.1f公里", session.cinema.distance)).font(.caption2).foregroundStyle(Palette.muted) }
            }.padding(.vertical, 5).contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
}
