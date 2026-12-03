import XCTest
import UIKit
@testable import MOVA

final class TypographyTests: XCTestCase {
    @MainActor func testMeasuredChineseLabelsAcrossWidthsAndFontSizes() {
        let samples = Catalog.movies.map(\.title) + [
            "好故事，值得被回应。", "找到你的理想影厅。", "祝你观影愉快——电子票已就绪",
            "还没有电影订单，选一部喜欢的吧。", "电影票×2，合计¥91，优惠后¥81。",
            "订单、收藏与偏好保存在当前设备，不跨设备同步。",
            "《电影之夜》优惠券，满¥50可用。"
        ]
        for category in [UIContentSizeCategory.large, .extraExtraExtraLarge, .accessibilityLarge] {
            let trait = UITraitCollection(preferredContentSizeCategory: category)
            for style in [UIFont.TextStyle.body, .title2] {
                let font = UIFont.preferredFont(forTextStyle: style, compatibleWith: trait)
                for width: CGFloat in [144, 180, 240, 288, 353, 430, 600] {
                    guard width >= font.pointSize * 3 else { continue }
                    for text in samples {
                        let label = ChineseLabel()
                        label.configure(text: text, font: font, color: .label, alignment: .left)
                        let measured = label.measuredSize(width: width)
                        XCTAssertEqual(measured.width, width)
                        XCTAssertEqual(label.accessibilityLabel, text)
                        let lines = label.attributedText!.string.components(separatedBy: "\n")
                        XCTAssertEqual(lines.joined(), text)
                        for line in lines {
                            XCTAssertFalse(ChineseLineBreaker.orphan(line), "Orphan: \(lines), width \(width), font \(font.pointSize)")
                            XCTAssertFalse(ChineseLineBreaker.closing.contains(line.first!))
                            XCTAssertFalse(ChineseLineBreaker.opening.contains(line.last!))
                            let actualWidth = (line as NSString).size(withAttributes: [.font: font]).width
                            XCTAssertLessThanOrEqual(actualWidth, width + 0.5)
                        }
                        let rect = label.textRect(forBounds: CGRect(origin: .zero, size: CGSize(width: width, height: 10000)), limitedToNumberOfLines: 0)
                        XCTAssertLessThanOrEqual(rect.height, measured.height + 1, "Measured height clips text")
                        XCTAssertEqual(label.measuredSize(width: width), measured, "Cached measurement must stay stable")
                    }
                }
            }
        }
    }
}
