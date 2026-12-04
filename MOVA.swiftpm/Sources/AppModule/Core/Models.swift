import Foundation

struct Movie: Identifiable, Hashable {
    let id: String
    let title: String
    let englishTitle: String
    let genre: String
    let score: Double
    let duration: Int
    let comingSoon: Bool
    var poster: String { id }
    var synopsis: String {
        switch id {
        case "resident": return "时隔九年，《生化危机》系列重返内地大银幕，生化异种肆虐，重启噩梦之源！准备好迎接这场极限求生挑战了吗？"
        case "detective": return "一份尘封的档案，一段被遗忘的往事。刑警沿着细微的线索重返旧案现场，在真相与记忆之间寻找答案。"
        case "wick": return "约翰·威克踏上新的旅途，在陌生城市中迎接前所未有的挑战。"
        case "dune": return "沙海无垠，命运再起。重返厄拉科斯，见证一场跨越星际的旅程。"
        default: return "当新的危机打破世界的平静，英雄们再次集结，共同寻找未来的答案。"
        }
    }
}
struct Cinema: Identifiable, Hashable {
    let id: String
    let name: String
    let address: String
    let district: String
    let distance: Double
    let tags: [String]
    let priceCents: Int
}
struct Screening: Identifiable, Hashable {
    let id: String
    let time: String
    let cinemaID: String
    let format: String
    let hall: String
    let priceCents: Int
    var cinema: Cinema { Catalog.cinema(cinemaID) }
}
struct Coupon: Identifiable, Hashable {
    let id: String
    let title: String
    let valueCents: Int
    let minimumCents: Int
}
enum PaymentMethod: String, CaseIterable, Codable, Identifiable {
    case wechat = "微信支付", alipay = "支付宝", card = "演示信用卡"
    var id: String { rawValue }
    var symbol: String { self == .card ? "creditcard.fill" : "message.fill" }
}
enum OrderStatus: String, Codable, CaseIterable {
    case pending, paid, expired, cancelled
    var label: String {
        switch self { case .pending: return "待支付"; case .paid: return "已完成"
        case .expired: return "已过期"; case .cancelled: return "已取消" }
    }
}
struct BookingDraft: Codable, Equatable {
    var movieID: String
    var screeningID: String
    var day: String
    var seats: [String] = []
    var couponID: String? = "night"
}
struct Bill: Codable, Equatable {
    let subtotalCents: Int
    let discountCents: Int
    var totalCents: Int { subtotalCents - discountCents }
}
struct TicketOrder: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    let movieID: String
    var screeningID: String
    var day: String
    var seats: [String]
    let unitPriceCents: Int
    var couponID: String?
    var bill: Bill
    var status: OrderStatus = .pending
    let createdAt: Date
    let expiresAt: Date
    var fulfillment: Fulfillment?
    var transitionAt: Date?
    var simulateIssueFailure: Bool?
    var paidAt: Date?
    var payment: PaymentMethod = .wechat
    var shortID: String { String(id.uuidString.prefix(8)).uppercased() }
    var movie: Movie { Catalog.movie(movieID) }
    var screening: Screening { Catalog.screening(screeningID) }
}
struct Reservation: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    let movieID: String
    var cinemaID: String
    var day: String
    var count: Int
    var budgetCents: Int
    var reminderEnabled: Bool = true
}
struct FilmReview: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    let movieID: String
    let author: String
    let score: Double
    let text: String
    var containsSpoilers: Bool?
    let createdAt: Date
}
struct Preferences: Codable, Equatable {
    var city = "杭州"
    var orderNotifications = true
    var releaseNotifications = true
    var recommendations = false
    var payment: PaymentMethod = .wechat
}
struct AppSnapshot: Codable, Equatable {
    var version = 1
    var nickname = ""
    var wishes: Set<String> = []
    var seen: Set<String> = []
    var orders: [TicketOrder] = []
    var reservations: [Reservation] = []
    var reviews: [FilmReview] = []
    var likedReviews: Set<UUID> = []
    var preferences = Preferences()
    var draft: BookingDraft?
    var usedCoupons: Set<String> { Set(orders.filter { $0.status == .paid && $0.delivery != .refunded }.compactMap(\.couponID)) }
}

enum DayKey {
    static var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        return c
    }
    static func string(_ date: Date) -> String {
        let f = DateFormatter(); f.calendar = calendar; f.timeZone = calendar.timeZone
        f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
    static func date(_ key: String) -> Date? {
        let f = DateFormatter(); f.calendar = calendar; f.timeZone = calendar.timeZone
        f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"; f.isLenient = false
        guard let date = f.date(from: key), string(date) == key else { return nil }
        return date
    }
    static func upcoming(now: Date = Date()) -> [String] {
        (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: now) }.map(string)
    }
    static func label(_ key: String) -> String {
        guard let d = date(key) else { return key }
        let f = DateFormatter(); f.locale = Locale(identifier: "zh_CN"); f.timeZone = calendar.timeZone
        f.dateFormat = "M月d日 EEE"; return f.string(from: d)
    }
}
enum Money {
    static func text(_ cents: Int) -> String {
        let sign = cents < 0 ? "−" : ""
        let value = abs(cents)
        return sign + "¥" + (value % 100 == 0 ? "\(value / 100)" : String(format: "%d.%02d", value / 100, value % 100))
    }
}
