import XCTest
import UIKit
import SwiftUI
@testable import MOVA

final class TypographyTests: XCTestCase {
    @MainActor func testMeasuredChineseLabelsAcrossWidthsAndFontSizes() async {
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
    @MainActor func testLongNoticeActuallyShrinksInsideAnHStack() async throws {
        let copy = "影片、评分和排片为原型示例，非实时上映信息。订单、收藏与偏好保存在当前设备，不跨设备同步。"
        for width: CGFloat in [320, 507, 834] {
            let host = UIHostingController(rootView: Page { InfoNotice(text: copy) })
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: width, height: 900))
            window.rootViewController = host
            window.makeKeyAndVisible()
            defer { window.isHidden = true }
            host.view.setNeedsLayout(); host.view.layoutIfNeeded()
            try await Task.sleep(nanoseconds: 100_000_000)
            host.view.layoutIfNeeded()
            @MainActor func descendants(_ view: UIView) -> [ChineseLabel] {
                (view as? ChineseLabel).map { [$0] } ?? view.subviews.flatMap(descendants)
            }
            let labels = descendants(host.view).filter { $0.accessibilityLabel == copy }
            XCTAssertEqual(labels.count, 1, "The notice must actually be rendered")
            for label in labels {
                let frame = label.convert(label.bounds, to: host.view)
                XCTAssertGreaterThan(frame.width, 0)
                XCTAssertGreaterThanOrEqual(frame.minX, -1)
                XCTAssertLessThanOrEqual(frame.maxX, host.view.bounds.width + 1, "Notice must fit the proposed window width")
                XCTAssertEqual(label.attributedText?.string.replacingOccurrences(of: "\n", with: ""), copy)
                let rect = label.textRect(forBounds: CGRect(x: 0, y: 0, width: label.bounds.width, height: 10000), limitedToNumberOfLines: 0)
                XCTAssertLessThanOrEqual(rect.height, label.bounds.height + 1, "Hosted text must not be clipped")
            }
        }
    }

}
