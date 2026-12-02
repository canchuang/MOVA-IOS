import Foundation

enum Catalog {
    static let movies: [Movie] = [
        .init(id: "resident", title: "生化危机：爆发夜", englishTitle: "Resident Evil", genre: "科幻 · 惊悚", score: 7.8, duration: 94, comingSoon: false),
        .init(id: "detective", title: "神探之痕迹", englishTitle: "The Silent Trace", genre: "犯罪 · 悬疑", score: 7.5, duration: 118, comingSoon: false),
        .init(id: "wick", title: "疾速追杀：第四章", englishTitle: "John Wick", genre: "动作 · 犯罪", score: 8.3, duration: 169, comingSoon: true),
        .init(id: "dune", title: "沙丘3", englishTitle: "Dune: Part Three", genre: "科幻 · 冒险", score: 8.6, duration: 156, comingSoon: true),
        .init(id: "avengers", title: "复仇者联盟5：末日", englishTitle: "Avengers: Doomsday", genre: "科幻 · 动作", score: 8.2, duration: 142, comingSoon: true)
    ]
    static let cinemas: [Cinema] = [
        .init(id: "starlight", name: "星光影城", address: "滨兴路88号", district: "滨江区", distance: 1.2, tags: ["IMAX", "杜比音效"], priceCents: 4550),
        .init(id: "park", name: "公园景观 IMAX", address: "江南大道12号", district: "西湖区", distance: 2.7, tags: ["IMAX 激光", "可改签"], priceCents: 5500),
        .init(id: "river", name: "河畔影城", address: "河畔路301号", district: "滨江区", distance: 4.3, tags: ["标准厅", "可退票"], priceCents: 4000),
        .init(id: "aurora", name: "极光影城", address: "解放东路66号", district: "上城区", distance: 8.6, tags: ["IMAX", "情侣座"], priceCents: 4200),
        .init(id: "lumiere", name: "卢米埃影厅", address: "文一西路88号", district: "西湖区", distance: 2.1, tags: ["杜比全景声"], priceCents: 4300)
    ]
    static let screenings: [Screening] = {
        let values = [("12:40", 0, "2D"), ("13:10", 1, "IMAX"), ("13:40", 2, "2D"), ("14:10", 3, "IMAX"), ("14:45", 4, "2D"), ("18:40", 0, "2D"), ("19:20", 1, "IMAX"), ("20:40", 0, "3D")]
        return values.enumerated().map { i, v in
            Screening(id: "s\(i)", time: v.0, cinemaID: cinemas[v.1].id, format: v.2, hall: "\(i % 3 + 1)号厅", priceCents: cinemas[v.1].priceCents)
        }
    }()
    static let coupons: [Coupon] = [
        .init(id: "night", title: "电影之夜", valueCents: 1000, minimumCents: 5000),
        .init(id: "weekend", title: "周末相约", valueCents: 1500, minimumCents: 10000),
        .init(id: "welcome", title: "新朋友见面礼", valueCents: 500, minimumCents: 3000)
    ]
    static let sold: Set<String> = ["A1", "B7", "B8", "C3", "C4", "D5", "D6", "D7", "E5", "E6", "E7", "E8", "F6", "F7", "G2"]
    static func movie(_ id: String) -> Movie { movies.first { $0.id == id } ?? movies[0] }
    static func cinema(_ id: String) -> Cinema { cinemas.first { $0.id == id } ?? cinemas[0] }
    static func screening(_ id: String) -> Screening { screenings.first { $0.id == id } ?? screenings[0] }
    static let sampleReview = FilmReview(id: UUID(uuidString: "11111111-1111-4111-8111-111111111111")!, movieID: "resident", author: "Noah W.", score: 7.8, text: "此片制作的最高水准——克制、富有氛围感，又静水深流般地打动人心。", createdAt: Date(timeIntervalSince1970: 0))
}
