#if DEBUG
import SwiftUI

/// Isolated UI-test surface, enabled only by an explicit debug launch argument.
/// Uses the same production PrimaryButton in scroll, footer and sheet contexts.
struct ButtonTapProbe: View {
    @State private var count = 0
    @State private var sheetCount = 0
    @State private var sheet = false
    var body: some View {
        NavigationStack {
            Page {
                PrimaryButton(title: "正文按钮") { count += 1 }
                PrimaryButton(title: "不可用按钮", disabled: true) { count += 100 }
                Text("点击次数：\(count)").accessibilityIdentifier("tap-count")
                Button("打开弹窗") { sheet = true }
                Color.clear.frame(height: 700)
            }.navigationTitle("按键回归测试")
                .bottomAction { PrimaryButton(title: "底部按钮") { count += 1 } }
        }
        .sheet(isPresented: $sheet) {
            Page {
                Text("弹窗点击次数：\(sheetCount)").accessibilityIdentifier("sheet-count")
                PrimaryButton(title: "弹窗按钮") { sheetCount += 1 }
                PrimaryButton(title: "关闭弹窗") { sheet = false }
            }
        }
    }
}
#endif
