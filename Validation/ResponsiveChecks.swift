import Foundation

@main struct ResponsiveChecks {
    static var checks = 0
    static func expect(_ value: @autoclosure () -> Bool, _ message: String) { precondition(value(), message); checks += 1 }
    static func measure(_ text: String) -> Double { text.reduce(0) { $0 + (ChineseLineBreaker.isHan($1) || ChineseLineBreaker.closing.contains($1) || ChineseLineBreaker.opening.contains($1) ? 1 : 0.55) } }
    static func main() {
        let samples = ["生化危机：爆发夜", "复仇者联盟5：末日", "好故事，值得被回应。", "寻找你的下一部电影", "还没有电影订单，选一部喜欢的吧。", "订单、收藏与偏好保存在当前设备，不跨设备同步。", "《电影之夜》优惠券，满¥50可用。", "英语 · IMAX · 1号厅", "因为你关注了科幻与惊悚", "电影票×2，合计¥91，优惠后¥81。"]
        for text in samples {
            for width in [5.0, 6, 7, 8, 10, 12, 16, 24] {
                let lines = ChineseLineBreaker.lines(text, width: width, measure: measure)
                expect(lines.joined() == text, "Original text preserved: \(text)")
                for line in lines {
                    expect(measure(line) <= width + 0.1, "No overflow: \(line)")
                    expect(!ChineseLineBreaker.orphan(line), "No single Han line: \(text) => \(lines)")
                    expect(!ChineseLineBreaker.closing.contains(line.first!), "No closing punctuation at line start: \(lines)")
                    expect(!ChineseLineBreaker.opening.contains(line.last!), "No opening punctuation at line end")
                }
            }
        }
        let paragraphs = "第一段文字。\n第二段文字，不能丢失。"
        let lines = ChineseLineBreaker.lines(paragraphs, width: 8, measure: measure)
        expect(lines.joined().replacingOccurrences(of: "\n", with: "") == paragraphs.replacingOccurrences(of: "\n", with: ""), "Paragraph preservation")
        for width in [320.0, 375, 430, 507, 600, 768, 834, 1024, 1366] {
            let inner = width - 2 * ResponsiveRules.gutter(width: width)
            for compact in [true, false] {
                let count = ResponsiveRules.columns(width: inner, compact: compact, accessibility: false)
                expect(count >= 1 && count <= (compact ? 5 : 4), "Grid count bounded")
                expect((inner - Double(count - 1) * 14) / Double(count) >= (compact ? 104 : 132), "Readable tile width")
            }
            expect(ResponsiveRules.columns(width: inner, compact: false, accessibility: true) == 1, "Accessibility linear layout")
            expect(!ResponsiveRules.sidebar(width: min(width, 834), accessibility: false), "No sidebar in compact iPad split width")
        }
        print("PASS: \(checks) responsive and Chinese line-breaking checks")
    }
}
