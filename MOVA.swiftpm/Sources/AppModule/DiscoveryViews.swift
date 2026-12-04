import SwiftUI

struct MoviesHome: View {
    @EnvironmentObject private var store: MOVAStore
    @EnvironmentObject private var router: Router
    private var featured: Movie { DiscoveryGuide.featured(store.snapshot) }
    var body: some View {
        Page {
            HStack {
                Button { router.sheet = .city } label: { Label(store.snapshot.preferences.city, systemImage: "mappin.circle").font(.subheadline.bold()) }
                Spacer()
                Button { router.sheet = .profile } label: { Image(systemName: store.snapshot.nickname.isEmpty ? "person.circle" : "person.crop.circle.fill").font(.title2) }.accessibilityLabel("影迷档案")
            }
            TimelineView(.periodic(from: .now, by: 30)) { context in HomeBookingShortcuts(now: context.date) }
            Group {
                NavigationLink(value: Route.movie(featured.id)) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(DiscoveryGuide.recommendationReason(for: featured, state: store.snapshot) == nil ? "热映精选" : "收藏相关推荐").font(.caption).fixedSize().padding(6).background(Palette.accent.opacity(0.7), in: Capsule())
                        ChineseText(featured.title, style: .title2, weight: .bold, color: .white)
                        ChineseText(DiscoveryGuide.recommendationReason(for: featured, state: store.snapshot) ?? "热映示例 · 查看影院与场次", style: .caption1, color: .white)
                    }.padding(18).frame(maxWidth: .infinity, minHeight: 180, alignment: .bottomLeading)
                    .foregroundStyle(.white)
                    .background { GeometryReader { geometry in ZStack { Artwork(name: featured.id == "resident" ? "still2" : featured.poster).frame(width: geometry.size.width, height: geometry.size.height).clipped(); LinearGradient(colors: [.clear, .black.opacity(0.8)], startPoint: .top, endPoint: .bottom) } } }
                    .clipShape(RoundedRectangle(cornerRadius: 22))
                }.buttonStyle(.plain)
            }
            section("热映中", filter: "热映")
            MovieGrid(movies: Catalog.movies.filter { !$0.comingSoon })
            section("即将上映", filter: "待映")
            MovieGrid(movies: Catalog.movies.filter(\.comingSoon), compact: true)
            NavigationLink(value: Route.community) { Label { VStack(alignment: .leading, spacing: 5) { ChineseText("散场以后，聊聊电影", style: .headline, weight: .semibold); ChineseText("看看影迷们的银幕故事", style: .caption1, color: .secondaryLabel) } } icon: { Image(systemName: "bubble.left.and.bubble.right").font(.title2).padding(.trailing, 8) }.frame(maxWidth: .infinity, alignment: .leading).surface() }.buttonStyle(.plain)
            if store.snapshot.nickname.isEmpty { PrimaryButton(title: "设置影迷昵称") { router.sheet = .profile } }
            InfoNotice(text: "影片、评分和排片为原型示例，非实时上映信息。")
        }
    }
    private func section(_ title: String, filter: String) -> some View {
        HStack { Heading(title: title); Spacer(); NavigationLink(value: Route.movies(filter)) { Text("全部").font(.subheadline).foregroundStyle(Palette.muted) } }
    }
}
struct MovieListView: View {
    let initialFilter: String
    @State private var filter = "热映"
    private var movies: [Movie] {
        if filter == "排行" { return Catalog.movies.sorted { $0.score > $1.score } }
        return Catalog.movies.filter { filter == "待映" ? $0.comingSoon : !$0.comingSoon }
    }
    var body: some View { Page { Picker("影片分类", selection: $filter) { ForEach(["热映", "待映", "排行"], id: \.self) { Text($0) } }.pickerStyle(.segmented); MovieGrid(movies: movies) }.navigationTitle("发现电影").onAppear { filter = initialFilter } }
}
enum MovieSection: String, CaseIterable, Identifiable {
    case details, cinemas
    var id: String { rawValue }
    var title: String { self == .details ? "详情" : "影院" }
}

struct MovieSectionBar: View {
    @Binding var selection: MovieSection
    var body: some View {
        HStack(spacing: 0) {
            ForEach(MovieSection.allCases) { item in
                Button { selection = item } label: {
                    VStack(spacing: 0) {
                        Text(item.title).font(.headline).fontWeight(selection == item ? .bold : .regular)
                            .foregroundStyle(selection == item ? Color.primary : Palette.muted)
                            .lineLimit(1).minimumScaleFactor(0.7)
                            .padding(.horizontal, 12).padding(.vertical, 16)
                            .frame(maxWidth: .infinity)
                        Rectangle().fill(selection == item ? Palette.accent : .clear).frame(height: 3)
                    }.contentShape(Rectangle())
                }.buttonStyle(.plain)
                    .accessibilityIdentifier("movie-section-" + item.rawValue)
                    .accessibilityAddTraits(selection == item ? [.isSelected] : [])
            }
        }.frame(maxWidth: 960)
            .background(alignment: .bottom) { Rectangle().fill(Palette.line).frame(height: 1) }
            .frame(maxWidth: .infinity).background(Palette.background)
            .accessibilityIdentifier("movie-section-tabs")
    }
}

struct MovieDetail: View {
    let movieID: String
    let cinemaID: String?
    @State private var section: MovieSection
    @EnvironmentObject private var store: MOVAStore
    @EnvironmentObject private var router: Router
    @State private var expanded = false
    private var movie: Movie { Catalog.movie(movieID) }
    init(movieID: String, cinemaID: String? = nil, initialSection: MovieSection = .details) {
        self.movieID = movieID; self.cinemaID = cinemaID
        _section = State(initialValue: initialSection)
    }
    var body: some View {
        VStack(spacing: 0) {
            // This bar sits below the navigation title, outside both scroll views.
            MovieSectionBar(selection: $section)
            ZStack {
                // Keep both branches mounted so each retains scroll and filter state.
                detailsPage
                    .opacity(section == .details ? 1 : 0)
                    .allowsHitTesting(section == .details)
                    .accessibilityHidden(section != .details)
                    .zIndex(section == .details ? 1 : 0)
                cinemasPage
                    .opacity(section == .cinemas ? 1 : 0)
                    .allowsHitTesting(section == .cinemas)
                    .accessibilityHidden(section != .cinemas)
                    .zIndex(section == .cinemas ? 1 : 0)
            }
        }.background(Palette.background)
            .navigationTitle(movie.title).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { ShareLink(item: "\(movie.title) · \(movie.genre) · 来 MOVA 发现好电影") { Image(systemName: "square.and.arrow.up") }.accessibilityLabel("分享电影") } }
    }
    @ViewBuilder private var cinemasPage: some View {
        if movie.comingSoon {
            Page {
                EmptyMessage(title: "影片尚未开售", detail: "先保存影院与观影偏好，期待上映的那一天。")
                PrimaryButton(title: "预约抢票") { router.sheet = .reservation(movieID) }
            }
        } else {
            SessionsView(movieID: movieID, cinemaID: cinemaID)
        }
    }
    private var detailsPage: some View {
        Page {
            hero
            if movieID == "resident" {
                Button { router.sheet = .trailer } label: {
                    ZStack { Artwork(name: "trailer").frame(height: 180).clipped(); Image(systemName: "play.circle").font(.system(size: 56, weight: .ultraLight)).foregroundStyle(.white) }
                }.buttonStyle(.plain).clipShape(RoundedRectangle(cornerRadius: 18)).accessibilityLabel("查看预告片")
            }
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    Text(String(format: "%.1f", movie.score)).font(.largeTitle.bold())
                    Text("原型示例评分").font(.subheadline).foregroundStyle(Palette.muted)
                }
                let scores = DiscoveryGuide.localScores(movieID: movieID, state: store.snapshot)
                if !scores.isEmpty {
                    ChineseText(String(format: "本机影评均分 %.1f · %d 条", scores.reduce(0, +) / Double(scores.count), scores.count), style: .subheadline)
                }
                InfoNotice(text: "示例评分来自设计稿。你发表的影评仅用于当前设备的均分，不代表平台整体口碑。")
            }.frame(maxWidth: .infinity, alignment: .leading).surface()
            TagFlow(spacing: 18) {
                Button { store.toggleWish(movieID) } label: { Label(store.snapshot.wishes.contains(movieID) ? "已想看" : "想看", systemImage: store.snapshot.wishes.contains(movieID) ? "heart.fill" : "heart") }
                Button { store.toggleSeen(movieID) } label: { Label(store.snapshot.seen.contains(movieID) ? "已看过" : "看过", systemImage: "eye") }
                Button { router.push(.review(movieID)) } label: { Label("写影评", systemImage: "bubble.left") }
            }.font(.footnote)
            Heading(title: "简介")
            ChineseText(movie.synopsis + (expanded ? "\n\n故事中每一份看似平常的线索，都可能通往未知的转折。更多剧情，等待在大银幕上揭晓。" : ""), style: .subheadline, color: .secondaryLabel)
            Button(expanded ? "收起" : "…展开") { withAnimation { expanded.toggle() } }.font(.footnote).frame(maxWidth: .infinity, alignment: .trailing)
            if let reason = DiscoveryGuide.recommendationReason(for: movie, state: store.snapshot) {
                VStack(alignment: .leading, spacing: 12) {
                    ChineseText("推荐依据", style: .subheadline, weight: .semibold, color: UIColor(Palette.accent))
                    InfoNotice(text: reason)
                }.frame(maxWidth: .infinity, alignment: .leading).surface()
            }
            if movieID == "resident" {
                Heading(title: "剧照")
                HStack { still("still1"); still("still2") }
            }
            HStack { Heading(title: "评论"); Spacer(); NavigationLink("全部", value: Route.community).font(.subheadline) }
            if let review = store.snapshot.reviews.first(where: { $0.movieID == movieID }) { ReviewCard(review: review) } else if movieID == "resident" { ReviewCard(review: Catalog.sampleReview) } else { ChineseText("暂时没有影评，分享你的第一份感受吧。", style: .subheadline, color: .secondaryLabel) }
            Heading(title: "更多电影")
            MovieGrid(movies: Catalog.movies.filter { $0.id != movieID }.prefix(3).map { $0 }, compact: true)
        }
        .bottomAction { PrimaryButton(title: movie.comingSoon ? "预约抢票" : "查找场次", action: openSessions) }
    }
    private var hero: some View {
        VStack(alignment: .leading, spacing: 8) {
            ChineseText(movie.genre, style: .caption1, color: .white)
            ChineseText(movie.title, style: .title1, weight: .bold, color: .white)
            ChineseText(movie.englishTitle, style: .caption1, color: .white)
            ChineseText("\(movie.duration)分钟 · 原型示例信息", style: .caption1, color: .white)
        }.padding(20).frame(maxWidth: .infinity, minHeight: 300, alignment: .bottomLeading)
        .background {
            GeometryReader { geometry in
                ZStack { Artwork(name: movieID == "resident" ? "detail" : movie.poster).frame(width: geometry.size.width, height: geometry.size.height).clipped(); LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom) }
            }
        }.clipShape(RoundedRectangle(cornerRadius: 22))
    }
    private func still(_ name: String) -> some View {
        Button { router.sheet = .image(name) } label: { Artwork(name: name).frame(height: 110).clipped().clipShape(RoundedRectangle(cornerRadius: 15)) }.buttonStyle(.plain).accessibilityLabel("放大剧照")
    }
    private func openSessions() { if movie.comingSoon { router.sheet = .reservation(movieID) } else { section = .cinemas } }
}
struct SearchView: View {
    @State private var query = ""
    private var movies: [Movie] { Catalog.movies.filter { query.isEmpty || ($0.title + $0.englishTitle + $0.genre).localizedCaseInsensitiveContains(query) } }
    private var cinemas: [Cinema] { Catalog.cinemas.filter { query.isEmpty || ($0.name + $0.address).localizedCaseInsensitiveContains(query) } }
    var body: some View {
        Page {
            if query.isEmpty { ChineseText("试试搜索：生化危机、沙丘、IMAX", style: .footnote, color: .secondaryLabel) }
            Heading(title: "电影 · \(movies.count)"); MovieGrid(movies: movies)
            Heading(title: "影院 · \(cinemas.count)")
            ForEach(cinemas) { cinema in NavigationLink(value: Route.cinema(cinema.id)) { CinemaCard(cinema: cinema) }.buttonStyle(.plain) }
            if movies.isEmpty && cinemas.isEmpty { EmptyMessage(title: "没有找到相关结果", detail: "试试影片名、类型或影院名。") }
        }.navigationTitle("搜索").searchable(text: $query, prompt: "搜索电影、影院").textInputAutocapitalization(.never)
    }
}
