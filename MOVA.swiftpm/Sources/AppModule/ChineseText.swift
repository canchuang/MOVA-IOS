import SwiftUI
import UIKit

/// Expands vertically, follows Dynamic Type, and uses the actual proposed width.
/// Explicitly measured display lines prevent an isolated Han character or punctuation.
struct ChineseText: UIViewRepresentable {
    let text: String
    var style: UIFont.TextStyle = .body
    var weight: UIFont.Weight = .regular
    var color: UIColor = .label
    var alignment: NSTextAlignment = .left
    init(_ text: String, style: UIFont.TextStyle = .body, weight: UIFont.Weight = .regular,
         color: UIColor = .label, alignment: NSTextAlignment = .left) {
        self.text = text; self.style = style; self.weight = weight; self.color = color; self.alignment = alignment
    }
    func makeUIView(context: Context) -> ChineseLabel { ChineseLabel() }
    func updateUIView(_ label: ChineseLabel, context: Context) { configure(label, context: context) }
    func sizeThatFits(_ proposal: ProposedViewSize, uiView label: ChineseLabel, context: Context) -> CGSize? {
        configure(label, context: context)
        // HStack probes a zero width to learn whether a label can shrink.
        // Returning the unwrapped ideal width here would make long copy overflow.
        if let offered = proposal.width, offered <= 0 { return CGSize(width: 0, height: 0) }
        let offered = proposal.width ?? label.idealWidth
        let width = offered.isFinite ? offered : label.idealWidth
        return label.measuredSize(width: width)
    }
    private func configure(_ label: ChineseLabel, context: Context) {
        let size = UITraitCollection(preferredContentSizeCategory: context.environment.sizeCategory.uiCategory)
        let base = UIFont.preferredFont(forTextStyle: style, compatibleWith: size)
        label.configure(text: text, font: .systemFont(ofSize: base.pointSize, weight: weight), color: color, alignment: alignment)
    }
}
final class ChineseLabel: UILabel {
    private var source = ""
    var idealWidth: CGFloat { max(1, (source as NSString).size(withAttributes: [.font: font as Any]).width) }
    private var configured = false
    private var cachedWidth: CGFloat = -1
    private var cachedSize = CGSize.zero
    private var lineSpacing: CGFloat { font.pointSize * 0.22 }
    override init(frame: CGRect) {
        super.init(frame: frame)
        numberOfLines = 0; lineBreakMode = .byClipping; backgroundColor = .clear
        isAccessibilityElement = true
        setContentHuggingPriority(.defaultLow, for: .horizontal)
        setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
    func configure(text: String, font: UIFont, color: UIColor, alignment: NSTextAlignment) {
        // Compare font/color values, not debug descriptions containing object addresses.
        guard !configured || source != text || !font.isEqual(self.font) || !color.isEqual(textColor) || textAlignment != alignment else { return }
        configured = true; source = text; self.font = font; textColor = color; textAlignment = alignment
        accessibilityLabel = text; cachedWidth = -1; invalidateIntrinsicContentSize()
    }
    func measuredSize(width: CGFloat) -> CGSize {
        guard abs(width - cachedWidth) > 0.25 else { return cachedSize }
        let output = ChineseLineBreaker.lines(source, width: Double(width)) { line in
            Double((line as NSString).size(withAttributes: [.font: self.font as Any]).width)
        }
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineBreakMode = .byClipping; paragraph.alignment = textAlignment
        paragraph.lineSpacing = lineSpacing; paragraph.lineBreakStrategy = .standard
        attributedText = NSAttributedString(string: output.joined(separator: "\n"), attributes: [.font: font as Any, .foregroundColor: textColor as Any, .paragraphStyle: paragraph])
        cachedWidth = width
        cachedSize = CGSize(width: width, height: ceil(CGFloat(output.count) * font.lineHeight + CGFloat(max(0, output.count - 1)) * lineSpacing + 2))
        return cachedSize
    }
    override func layoutSubviews() { super.layoutSubviews(); if bounds.width > 0 { _ = measuredSize(width: bounds.width) } }
}
private extension ContentSizeCategory {
    var uiCategory: UIContentSizeCategory {
        switch self {
        case .extraSmall: return .extraSmall; case .small: return .small; case .medium: return .medium
        case .large: return .large; case .extraLarge: return .extraLarge; case .extraExtraLarge: return .extraExtraLarge
        case .extraExtraExtraLarge: return .extraExtraExtraLarge; case .accessibilityMedium: return .accessibilityMedium
        case .accessibilityLarge: return .accessibilityLarge; case .accessibilityExtraLarge: return .accessibilityExtraLarge
        case .accessibilityExtraExtraLarge: return .accessibilityExtraExtraLarge; case .accessibilityExtraExtraExtraLarge: return .accessibilityExtraExtraExtraLarge
        @unknown default: return .large
        }
    }
}
