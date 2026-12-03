import Foundation

enum ResponsiveRules {
    static func gutter(width: Double) -> Double { width < 380 ? 16 : width < 700 ? 20 : 28 }
    static func sidebar(width: Double, accessibility: Bool) -> Bool { width >= (accessibility ? 1100 : 900) }
    static func columns(width: Double, compact: Bool, accessibility: Bool) -> Int {
        guard !accessibility else { return 1 }
        let minimum = compact ? 104.0 : 132.0
        return max(1, min(compact ? 5 : 4, Int((max(0, width) + 14) / (minimum + 14))))
    }
}

/// Display-only line breaking: never inserts joiners or changes the stored/copied text.
/// A legal boundary obeys Chinese opening/closing punctuation and keeps ordinary
/// Latin words, decimal prices and number-unit pairs together when they fit.
enum ChineseLineBreaker {
    static let opening = Set("（【《〈「『〔［｛“‘([{«")
    static let closing = Set("，。、！？：；）】》〉」』〕］｝”’…％%℃°,.!?;:)]}»")
    static func isHan(_ c: Character) -> Bool {
        c.unicodeScalars.contains { (0x3400...0x9FFF).contains($0.value) || (0x20000...0x3134F).contains($0.value) }
    }
    static func asciiWord(_ c: Character) -> Bool {
        c.unicodeScalars.allSatisfy { (48...57).contains($0.value) || (65...90).contains($0.value) || (97...122).contains($0.value) || "._-/'".unicodeScalars.contains($0) }
    }
    static func legal(_ chars: [Character], _ i: Int) -> Bool {
        guard i > 0, i < chars.count else { return true }
        let left = chars[i - 1], right = chars[i]
        if opening.contains(left) || closing.contains(right) { return false }
        if asciiWord(left) && asciiWord(right) { return false }
        if "¥￥$".contains(left), right.isNumber { return false }
        if left.isNumber && "元分张人座号厅年月日点%％".contains(right) { return false }
        return true
    }
    static func orphan(_ value: String) -> Bool {
        let glyphs = value.filter { !$0.isWhitespace && !opening.contains($0) && !closing.contains($0) }
        return glyphs.count == 1 && glyphs.first.map(isHan) == true
    }
    static func lines(_ text: String, width: Double, measure: (String) -> Double) -> [String] {
        text.components(separatedBy: "\n").flatMap { paragraph -> [String] in
            let chars = Array(paragraph)
            guard !chars.isEmpty else { return [""] }
            guard width > 0 else { return [paragraph] }
            let count = chars.count
            var cost = Array(repeating: Double.infinity, count: count + 1)
            var next = Array(repeating: count, count: count + 1)
            cost[count] = 0
            for start in stride(from: count - 1, through: 0, by: -1) {
                var fit = start
                var candidates: [(Int, Double)] = []
                for end in (start + 1)...count {
                    let line = String(chars[start..<end])
                    let measured = measure(line)
                    if measured > width + 0.1 && end > start + 1 { break }
                    fit = end
                    if legal(chars, end) { candidates.append((end, measured)) }
                }
                // Only split an overlong Latin token if it cannot fit on any line.
                if candidates.isEmpty, fit > start { candidates = [(fit, measure(String(chars[start..<fit])))] }
                for (end, measured) in candidates where cost[end].isFinite {
                    let line = String(chars[start..<end])
                    let widow = orphan(line) && count > 1 ? 1_000_000.0 : 0
                    let punctuation = (chars[start].isWhitespace || closing.contains(chars[start]) || opening.contains(chars[end - 1])) ? 100_000.0 : 0
                    let ragged = end == count ? 0 : pow(max(0, width - measured) / max(1, width), 2)
                    let score = 1 + ragged + widow + punctuation + cost[end]
                    if score < cost[start] { cost[start] = score; next[start] = end }
                }
            }
            var result: [String] = []; var start = 0
            while start < count {
                let end = max(start + 1, next[start])
                result.append(String(chars[start..<min(end, count)])); start = end
            }
            return result
        }
    }
}
