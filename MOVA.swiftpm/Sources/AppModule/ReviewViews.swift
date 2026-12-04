import SwiftUI

struct ReviewCard: View {
    let review: FilmReview
    @State private var revealSpoilers = false
    @EnvironmentObject private var store: MOVAStore
    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(spacing: 12) {
                Text(String(review.author.prefix(1))).font(.headline).foregroundStyle(.white).frame(width: 36, height: 36).background(LinearGradient(colors: [.pink.opacity(0.6), .black], startPoint: .topLeading, endPoint: .bottomTrailing), in: Circle())
                VStack(alignment: .leading, spacing: 4) { ChineseText(review.author, style: .subheadline, weight: .semibold); Text(String(format: "%.1f 分 · 观影感受", review.score)).font(.caption2).foregroundStyle(Palette.muted) }
                Spacer()
            }
            NavigationLink(Catalog.movie(review.movieID).title, value: Route.movie(review.movieID)).font(.caption)
            if review.id == Catalog.sampleReview.id { Text("示例影评").font(.caption).foregroundStyle(Palette.muted) }
            if review.containsSpoilers == true && !revealSpoilers {
                Button { revealSpoilers = true } label: { Label("含剧透，点击查看", systemImage: "eye.slash").font(.subheadline).frame(maxWidth: .infinity, minHeight: 44) }.buttonStyle(.bordered)
            } else {
                ChineseText(review.text, style: .subheadline, color: .secondaryLabel)
                if review.containsSpoilers == true { Button("收起剧透") { revealSpoilers = false }.font(.caption) }
            }
            HStack { Spacer(); Button { store.toggleLike(review.id) } label: { Label(store.snapshot.likedReviews.contains(review.id) ? "已赞" : "赞", systemImage: store.snapshot.likedReviews.contains(review.id) ? "heart.fill" : "heart").font(.caption) } }
        }.frame(maxWidth: .infinity, alignment: .leading).surface()
    }
}
struct CommunityView: View {
    @EnvironmentObject private var store: MOVAStore
    @EnvironmentObject private var router: Router
    var body: some View {
        Page(maxWidth: 640) {
            VStack(alignment: .leading, spacing: 12) { Text("MOVA 影迷社区").font(.caption).foregroundStyle(Palette.accent); ChineseText("好故事，值得被回应。", style: .largeTitle, weight: .bold); ChineseText("分享你在大银幕前的那一刻。", style: .subheadline, color: .secondaryLabel) }
            PrimaryButton(title: "写影评") { router.push(.review(nil)) }
            ForEach(store.snapshot.reviews + [Catalog.sampleReview]) { review in ReviewCard(review: review) }
            InfoNotice(text: "演示社区仅在当前设备保存，不会发布到公共网络。")
        }.navigationTitle("散场以后")
    }
}
struct ReviewEditor: View {
    var movieID: String?
    @EnvironmentObject private var store: MOVAStore
    @EnvironmentObject private var router: Router
    @Environment(\.dismiss) private var dismiss
    @State private var selection = Catalog.movies[0].id
    @State private var score = 8.0
    @State private var text = ""
    @State private var containsSpoilers = false
    @FocusState private var editing: Bool
    var body: some View {
        Page(maxWidth: 640) {
            Picker("选择电影", selection: $selection) { ForEach(Catalog.movies) { movie in Text(movie.title).tag(movie.id) } }.pickerStyle(.menu).surface()
            VStack(spacing: 15) {
                Text("你的评分").font(.subheadline).foregroundStyle(Palette.muted)
                Text(String(format: "%.1f", score)).font(.system(size: 42, weight: .bold)).foregroundStyle(Palette.accent)
                HStack { ForEach(1...5, id: \.self) { i in Button { score = Double(i * 2) } label: { Image(systemName: Double(i * 2) <= score ? "star.fill" : "star").font(.title2) }.accessibilityLabel("评分\(i * 2)分") } }
                Slider(value: $score, in: 1...10, step: 0.5).accessibilityLabel("精确评分")
            }.surface()
            ZStack(alignment: .topLeading) {
                if text.isEmpty { Text("写下让你难忘的银幕瞬间……").foregroundStyle(Palette.muted).padding(.top, 12).padding(.leading, 5).allowsHitTesting(false) }
                TextEditor(text: $text).focused($editing).scrollContentBackground(.hidden).frame(minHeight: 220).accessibilityLabel("影评内容")
            }.font(.subheadline).surface().contentShape(Rectangle()).onTapGesture { editing = true }
            Toggle("这篇影评包含剧透", isOn: $containsSpoilers).font(.subheadline)
            Text("\(text.count)/500").font(.caption).foregroundStyle(Palette.muted).frame(maxWidth: .infinity, alignment: .trailing)
            if store.snapshot.nickname.isEmpty { Button("先填写影迷昵称") { router.sheet = .profile } }
        }
        .navigationTitle("写下观影感受")
        .bottomAction { PrimaryButton(title: "发布影评", disabled: text.trimmingCharacters(in: .whitespacesAndNewlines).count < 5) {
            guard !store.snapshot.nickname.isEmpty else { router.sheet = .profile; return }
            if store.postReview(movieID: selection, text: text, score: score, containsSpoilers: containsSpoilers) { editing = false; dismiss() }
        } }
        .toolbar { ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("完成") { editing = false } } }
        .onAppear { selection = movieID ?? Catalog.movies[0].id }
        .onChange(of: text) { _, value in if value.count > 500 { text = String(value.prefix(500)) } }
    }
}
