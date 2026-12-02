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
        Button(action: action) { Text(title).font(.system(size: 17, weight: .semibold)).frame(maxWidth: .infinity).padding(.vertical, 17) }
        .buttonStyle(.plain).foregroundStyle(.white)
        .background(disabled ? Color.gray.opacity(0.5) : Palette.accent, in: Capsule())
        .shadow(color: disabled ? .clear : Palette.accent.opacity(0.2), radius: 12, y: 7)
        .disabled(disabled).accessibilityIdentifier(title)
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
struct Page<Content: View>: View {
    let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        ScrollView { VStack(alignment: .leading, spacing: 20) { content }.padding(20).frame(maxWidth: 900).frame(maxWidth: .infinity) }
        .background(Palette.background).scrollDismissesKeyboard(.interactively)
    }
}
struct Heading: View {
    let title: String
    var body: some View { Text(title).font(.system(size: 21, weight: .bold)).foregroundStyle(.primary) }
}
struct Tag: View {
    let title: String
    var body: some View { Text(title).font(.caption).foregroundStyle(Palette.muted).padding(.horizontal, 8).padding(.vertical, 4).background(Palette.line.opacity(0.65), in: RoundedRectangle(cornerRadius: 5)) }
}
struct InfoNotice: View {
    let text: String
    var body: some View { Label(text, systemImage: "info.circle").font(.footnote).foregroundStyle(Palette.muted).fixedSize(horizontal: false, vertical: true) }
}
struct Poster: View {
    let movie: Movie
    var body: some View {
        GeometryReader { geo in Artwork(name: movie.poster).frame(width: geo.size.width, height: geo.size.height).clipped() }
        .aspectRatio(0.76, contentMode: .fit).clipShape(RoundedRectangle(cornerRadius: 15))
    }
}
struct MovieGrid: View {
    let movies: [Movie]
    var compact = false
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: compact ? 95 : 150), spacing: 14)], alignment: .leading, spacing: 20) {
            ForEach(movies) { movie in
                NavigationLink(value: Route.movie(movie.id)) {
                    VStack(alignment: .leading, spacing: 7) {
                        Poster(movie: movie)
                        Text(movie.title).font(.system(size: compact ? 13 : 15, weight: .semibold)).lineLimit(2).frame(maxWidth: .infinity, alignment: .leading)
                        Text(movie.comingSoon ? "即将上映" : String(format: "%.1f · %@", movie.score, movie.genre)).font(.caption).foregroundStyle(Palette.muted).lineLimit(1)
                    }
                }.buttonStyle(.plain)
            }
        }
    }
}
struct EmptyMessage: View {
    let title: String
    let detail: String
    var body: some View { ContentUnavailableView(title, systemImage: "ticket", description: Text(detail)).frame(maxWidth: .infinity).padding(.vertical, 50) }
}
struct PriceRow: View {
    let title: String
    let value: String
    var accent = false
    var body: some View { HStack { Text(title).foregroundStyle(Palette.muted); Spacer(); Text(value).fontWeight(.medium).foregroundStyle(accent ? Palette.accent : .primary) }.font(.subheadline) }
}
