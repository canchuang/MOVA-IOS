import SwiftUI

enum Palette {
    static let accent = Color(red: 1, green: 0.294, blue: 0.153)
    static let background = Color(red: 0.957, green: 0.961, blue: 0.969)
    static let line = Color(red: 0.86, green: 0.88, blue: 0.92)
    static let muted = Color(red: 0.49, green: 0.53, blue: 0.59)
}
enum AppAssets {
    static var bundle: Bundle {
        #if SWIFT_PACKAGE
        return .module
        #else
        return .main
        #endif
    }
}
struct Artwork: View {
    let name: String
    var body: some View { Image(name, bundle: AppAssets.bundle).resizable().scaledToFill().accessibilityHidden(true) }
}
struct PrimaryButton: View {
    let title: String
    var disabled = false
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline.weight(.semibold)).foregroundStyle(.white)
                .lineLimit(1).minimumScaleFactor(0.6)
                .padding(.horizontal, 18).padding(.vertical, 17)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(disabled ? Color.gray.opacity(0.5) : Palette.accent, in: Capsule())
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .shadow(color: disabled ? .clear : Palette.accent.opacity(0.2), radius: 12, y: 7)
        .disabled(disabled).accessibilityLabel(title).accessibilityIdentifier(title)
    }
}
struct Surface: ViewModifier {
    func body(content: Content) -> some View { content.padding(18).background(.white, in: RoundedRectangle(cornerRadius: 20)).overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Palette.line, lineWidth: 0.8)) }
}
extension View {
    func surface() -> some View { modifier(Surface()) }
    func bottomAction<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        safeAreaInset(edge: .bottom) { content().frame(maxWidth: 760).padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 10).frame(maxWidth: .infinity).background(.ultraThinMaterial) }
    }
}
private struct ContentWidthKey: EnvironmentKey { static let defaultValue: CGFloat = 350 }
extension EnvironmentValues {
    var contentWidth: CGFloat { get { self[ContentWidthKey.self] } set { self[ContentWidthKey.self] = newValue } }
}
struct Page<Content: View>: View {
    let content: Content
    let maximumWidth: CGFloat
    init(maxWidth: CGFloat = 960, @ViewBuilder content: () -> Content) { maximumWidth = maxWidth; self.content = content() }
    var body: some View {
        GeometryReader { geometry in
            let gutter = CGFloat(ResponsiveRules.gutter(width: Double(geometry.size.width)))
            let width = max(1, min(maximumWidth, geometry.size.width - gutter * 2))
            ScrollView {
                VStack(alignment: .leading, spacing: 20) { content }
                    .frame(width: width, alignment: .leading)
                    .environment(\.contentWidth, width)
                    .padding(.horizontal, gutter).padding(.vertical, 20)
                    .frame(maxWidth: .infinity)
            }.scrollDismissesKeyboard(.interactively)
        }.background(Palette.background)
    }
}
/// Keep labels in one piece; reflow the row when width or Dynamic Type needs it.
struct AdaptiveRow<Content: View>: View {
    @Environment(\.contentWidth) private var width
    @Environment(\.dynamicTypeSize) private var typeSize
    var threshold: CGFloat = 440
    let content: Content
    init(threshold: CGFloat = 440, @ViewBuilder content: () -> Content) { self.threshold = threshold; self.content = content() }
    var body: some View {
        let layout = width < threshold || typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 14))
        layout { content }
    }
}
struct TagFlow: Layout {
    var spacing: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(width: proposal.width ?? 350, subviews: subviews).size
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let layout = arrange(width: bounds.width, subviews: subviews)
        for (index, point) in layout.points.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + point.x, y: bounds.minY + point.y), anchor: .topLeading, proposal: .unspecified)
        }
    }
    private func arrange(width: CGFloat, subviews: Subviews) -> (size: CGSize, points: [CGPoint]) {
        var x: CGFloat = 0; var y: CGFloat = 0; var rowHeight: CGFloat = 0; var points: [CGPoint] = []
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > width { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            points.append(CGPoint(x: x, y: y)); x += size.width + spacing; rowHeight = max(rowHeight, size.height)
        }
        return (CGSize(width: width, height: y + rowHeight), points)
    }
}
struct Heading: View {
    let title: String
    var body: some View { ChineseText(title, style: .title3, weight: .bold) }
}
struct Tag: View {
    let title: String
    var body: some View { Text(title).font(.caption).foregroundStyle(Palette.muted).fixedSize().padding(.horizontal, 8).padding(.vertical, 4).background(Palette.line.opacity(0.65), in: RoundedRectangle(cornerRadius: 5)) }
}
struct InfoNotice: View {
    let text: String
    var body: some View { HStack(alignment: .top, spacing: 8) { Image(systemName: "info.circle").font(.footnote).foregroundStyle(Palette.muted).padding(.top, 2); ChineseText(text, style: .footnote, color: .secondaryLabel) } }
}
struct Poster: View {
    let movie: Movie
    var body: some View {
        GeometryReader { geo in Artwork(name: movie.poster).frame(width: geo.size.width, height: geo.size.height).clipped() }
        .aspectRatio(0.76, contentMode: .fit).clipShape(RoundedRectangle(cornerRadius: 15))
    }
}
struct AdaptiveGrid<Content: View>: View {
    @Environment(\.contentWidth) private var width
    @Environment(\.dynamicTypeSize) private var typeSize
    var compact = false
    let content: Content
    init(compact: Bool = false, @ViewBuilder content: () -> Content) { self.compact = compact; self.content = content() }
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(minimum: 0), spacing: 14), count: ResponsiveRules.columns(width: Double(width), compact: compact, accessibility: typeSize.isAccessibilitySize)), alignment: .leading, spacing: 20) { content }
    }
}
struct MovieGrid: View {
    @EnvironmentObject private var router: Router
    let movies: [Movie]
    var compact = false
    var body: some View {
        AdaptiveGrid(compact: compact) {
            ForEach(movies) { movie in
                VStack(alignment: .leading, spacing: 10) {
                    NavigationLink(value: Route.movie(movie.id)) {
                        VStack(alignment: .leading, spacing: 7) {
                            Poster(movie: movie)
                            ChineseText(movie.title, style: compact ? .footnote : .subheadline, weight: .semibold).allowsHitTesting(false)
                            ChineseText(movie.comingSoon ? "即将上映" : String(format: "%.1f · 示例评分 · %@", movie.score, movie.genre), style: .caption1, color: .secondaryLabel).allowsHitTesting(false)
                        }.contentShape(Rectangle())
                    }.buttonStyle(.plain)
                    if !compact {
                        Button {
                            if movie.comingSoon { router.sheet = .reservation(movie.id) }
                            else { router.push(.sessions(movie.id, nil)) }
                        } label: {
                            Text(movie.comingSoon ? "预约" : "购票").font(.subheadline.bold())
                                .lineLimit(1).frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
                        }.buttonStyle(.borderedProminent).tint(Palette.accent)
                    }
                }
            }
        }
    }
}
struct EmptyMessage: View {
    let title: String
    let detail: String
    var body: some View { VStack(spacing: 18) { Image(systemName: "ticket").font(.largeTitle).foregroundStyle(Palette.muted); ChineseText(title, style: .title3, weight: .semibold, alignment: .center); ChineseText(detail, style: .subheadline, color: .secondaryLabel, alignment: .center) }.frame(maxWidth: .infinity).padding(.vertical, 40) }
}
struct PriceRow: View {
    let title: String
    let value: String
    var accent = false
    var body: some View { HStack(alignment: .top, spacing: 14) { ChineseText(title, style: .subheadline, color: .secondaryLabel); Text(value).font(.subheadline.weight(.medium)).foregroundStyle(accent ? Palette.accent : .primary).fixedSize() } }
}
