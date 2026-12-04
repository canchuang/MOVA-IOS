import SwiftUI

enum RootTab: String, CaseIterable, Identifiable {
    case movies = "电影", cinemas = "影院", mine = "我的"
    var id: String { rawValue }
    var symbol: String {
        switch self { case .movies: return "play.fill"; case .cinemas: return "building.2.fill"; case .mine: return "person.fill" }
    }
}
enum Route: Hashable {
    case movie(String), movies(String), sessions(String, String?), cinema(String), search
    case seats, checkout, payment(UUID), success(UUID), ticket(UUID), order(UUID), orders
    case wishes, seen, reservations, reminders, coupons, notifications, paymentMethods, settings, about, community, review(String?)
}
enum AppSheet: Identifiable {
    case profile, city, reservation(String), image(String), trailer, address(String)
    var id: String {
        switch self { case .profile: return "profile"; case .city: return "city"; case .reservation(let id): return "reservation-" + id
        case .image(let id): return "image-" + id; case .trailer: return "trailer"; case .address(let id): return "address-" + id }
    }
}
@MainActor final class Router: ObservableObject {
    @Published var tab = RootTab.movies
    @Published var path: [Route] = []
    @Published var sheet: AppSheet?
    func push(_ route: Route) { path.append(route) }
    func home() { path = []; tab = .movies }
    func showPayment(_ id: UUID) { path = [.orders, .payment(id)] }
}

@main struct MOVAApp: App {
    @StateObject private var store = MOVAStore()
    @StateObject private var router = Router()
    var body: some Scene {
        WindowGroup {
            Group {
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("--button-tap-probe") { ButtonTapProbe() }
                else { MOVARoot() }
                #else
                MOVARoot()
                #endif
            }.environmentObject(store).environmentObject(router).tint(Palette.accent).preferredColorScheme(.light)
        }
    }
}
struct MOVARoot: View {
    @EnvironmentObject private var store: MOVAStore
    @EnvironmentObject private var router: Router
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var splash = true
    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    var body: some View {
        GeometryReader { geometry in
            let wide = ResponsiveRules.sidebar(width: Double(geometry.size.width), accessibility: typeSize.isAccessibilitySize)
            HStack(spacing: 0) {
                if wide { sidebar.frame(width: 230); Divider() }
                NavigationStack(path: $router.path) {
                    Group {
                        if wide { rootPage(router.tab) }
                        else {
                            TabView(selection: $router.tab) {
                                ForEach(RootTab.allCases) { tab in rootPage(tab).tag(tab).tabItem { Label(tab.rawValue, systemImage: tab.symbol) } }
                            }
                        }
                    }
                    .navigationTitle(wide ? router.tab.rawValue : "MOVA")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement: .topBarTrailing) { Button { router.push(.search) } label: { Image(systemName: "magnifyingglass") }.accessibilityLabel("搜索电影或影院") } }
                    .navigationDestination(for: Route.self) { route in destination(route) }
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            }.background(Palette.background)
        }
        .overlay { if splash { SplashView().transition(.opacity).onTapGesture { splash = false } } }
        .task { try? await Task.sleep(nanoseconds: 1_100_000_000); withAnimation(.easeOut(duration: 0.35)) { splash = false } }
        .onReceive(tick) { _ in store.refresh() }
        .onChange(of: scenePhase) { _, phase in if phase == .active { store.refresh() } }
        .sheet(item: $router.sheet) { value in
            NavigationStack { sheetContent(value).toolbar { ToolbarItem(placement: .cancellationAction) { Button("关闭") { router.sheet = nil } } } }
                .presentationDragIndicator(.visible)
        }
        .alert("MOVA", isPresented: Binding(get: { store.message != nil }, set: { if !$0 { store.message = nil } })) {
            Button("知道了") { store.message = nil }
        } message: { Text(store.message ?? "") }
    }
    private var sidebar: some View {
        ScrollView { VStack(alignment: .leading, spacing: 28) {
            HStack { Artwork(name: "logo").frame(width: 38, height: 32).clipped(); Text("MOVA").font(.title.bold()) }.padding(.top, 32)
            ChineseText("寻找你的下一部电影", style: .caption1, color: .secondaryLabel)
            ForEach(RootTab.allCases) { tab in
                Button { router.tab = tab; router.path = [] } label: {
                    Label(tab.rawValue, systemImage: tab.symbol).font(.headline).frame(maxWidth: .infinity, alignment: .leading).padding(14)
                        .background(router.tab == tab ? Palette.accent.opacity(0.12) : .clear, in: RoundedRectangle(cornerRadius: 13))
                }.buttonStyle(.plain).foregroundStyle(router.tab == tab ? Palette.accent : .primary)
            }
            Divider()
            Button { router.push(.community) } label: { Label("散场以后", systemImage: "bubble.left.and.bubble.right") }
            Spacer()
            Button { router.push(.settings) } label: { Label("设置", systemImage: "gearshape") }
            Text("原生交互演示").font(.caption2).foregroundStyle(Palette.muted)
        }.padding(22) }
    }
    @ViewBuilder private func rootPage(_ tab: RootTab) -> some View {
        switch tab { case .movies: MoviesHome(); case .cinemas: CinemasView(); case .mine: MineView() }
    }
    @ViewBuilder private func destination(_ route: Route) -> some View {
        switch route {
        case .movie(let id): MovieDetail(movieID: id)
        case .movies(let filter): MovieListView(initialFilter: filter)
        case .sessions(let id, let cinema): MovieDetail(movieID: id, cinemaID: cinema, initialSection: .cinemas)
        case .cinema(let id): CinemaDetail(cinemaID: id)
        case .search: SearchView()
        case .seats: SeatsView()
        case .checkout: CheckoutView()
        case .payment(let id): PaymentView(orderID: id)
        case .success(let id): TicketView(orderID: id, success: true)
        case .ticket(let id): TicketView(orderID: id)
        case .order(let id): OrderDetail(orderID: id)
        case .orders: OrdersView()
        case .wishes: CollectionView(seen: false)
        case .seen: CollectionView(seen: true)
        case .coupons: CouponsView()
        case .reservations: ReservationsView()
        case .reminders: ReservationsView(remindersOnly: true)
        case .notifications: NotificationsView()
        case .paymentMethods: PaymentMethodsView()
        case .settings: SettingsView()
        case .about: AboutView()
        case .community: CommunityView()
        case .review(let id): ReviewEditor(movieID: id)
        }
    }
    @ViewBuilder private func sheetContent(_ sheet: AppSheet) -> some View {
        switch sheet {
        case .profile: ProfileEditor()
        case .city: CityPicker()
        case .reservation(let id): ReservationEditor(movieID: id)
        case .image(let name): Page { Artwork(name: name).frame(height: 300).clipped().clipShape(RoundedRectangle(cornerRadius: 18)) }.navigationTitle("电影剧照")
        case .trailer: Page { Artwork(name: "trailer").frame(height: 220).clipped().clipShape(RoundedRectangle(cornerRadius: 18)); Heading(title: "预告片封面预览"); InfoNotice(text: "当前没有提供视频文件，补充后可接入原生播放器。") }.navigationTitle("预告片")
        case .address(let id): AddressView(cinema: Catalog.cinema(id))
        }
    }
}
struct SplashView: View {
    var body: some View {
        ZStack {
            Palette.background.ignoresSafeArea()
            Circle().fill(Palette.accent.opacity(0.08)).frame(width: 200).blur(radius: 40)
            VStack(spacing: 16) { Artwork(name: "logo").frame(width: 110, height: 83).clipped(); Text("MOVA").font(.system(size: 42, weight: .black)); Text("寻找你的下一部电影").font(.caption).tracking(3).foregroundStyle(Palette.muted) }
        }.accessibilityLabel("MOVA，寻找你的下一部电影")
    }
}
