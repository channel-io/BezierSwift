import SwiftUI
import Testing
import UIKit
@testable import BezierSwift

@Suite(.serialized)
@MainActor
struct BezierFontConfigurationTests {
  @Test func fontFamiliesCanBeReplacedAndResetIndependently() throws {
    defer {
      BezierSwift.setFont(nil)
      BezierSwift.setMonospaceFont(nil)
    }

    let regular = BTSemanticToken.textMedium()
    let bold = BTSemanticToken.textMedium(weight: .bold)
    let code = BTSemanticToken.codeMedium
    let standardDefault = regular.uiFont
    let codeDefault = code.uiFont
    let brand = try #require(UIFont(name: "HelveticaNeue-Bold", size: 24))
    let replacement = try #require(UIFont(name: "Georgia", size: 22))
    let codeFont = try #require(UIFont(name: "CourierNewPS-BoldMT", size: 19))

    BezierSwift.setFont(brand)
    #expect(regular.uiFont == brand.withSize(regular.fontSize))
    #expect(bold.uiFont == brand.withSize(bold.fontSize))
    #expect(regular.font == Font(brand.withSize(regular.fontSize)))
    #expect(code.uiFont == codeDefault)

    BezierSwift.setMonospaceFont(codeFont)
    BezierSwift.setFont(replacement)
    #expect(BezierFont.bold14.uiFont == replacement.withSize(14))
    #expect(BezierButtonSize.large.uiFont == replacement.withSize(16))
    #expect(regular.sizeAttributes()[.font] as? UIFont == replacement.withSize(regular.fontSize))
    #expect(code.uiFont == codeFont.withSize(code.fontSize))

    BezierSwift.setFont(nil)
    #expect(regular.uiFont == standardDefault)
    #expect(code.uiFont == codeFont.withSize(code.fontSize))

    BezierSwift.setMonospaceFont(nil)
    #expect(code.uiFont == codeDefault)
  }

  @Test func existingUIKitTextUpdatesAndRestoresItsDefault() throws {
    defer { BezierSwift.setFont(nil) }

    let area = BezierTextArea(placeholder: "Placeholder")
    area.text = "Text that is already displayed"
    let textView = try #require(area.subviews.compactMap { $0 as? UITextView }.first)
    let baseline = try #require(textView.textStorage.attribute(.font, at: 0, effectiveRange: nil) as? UIFont)
    let brand = try #require(UIFont(name: "Georgia-Bold", size: 26))

    BezierSwift.setFont(brand)
    #expect(textView.textStorage.attribute(.font, at: 0, effectiveRange: nil) as? UIFont
      == brand.withSize(baseline.pointSize))
    #expect(area.text == "Text that is already displayed")

    BezierSwift.setFont(nil)
    #expect(textView.textStorage.attribute(.font, at: 0, effectiveRange: nil) as? UIFont == baseline)
  }

  @Test func existingSwiftUITextUpdatesWhenCodeFontChanges() async throws {
    var textWidth: CGFloat = 0
    let sample = String(repeating: "i", count: 20)
    let host = UIHostingController(
      rootView: Text(sample)
        .applyBezierFontStyle(.codeMedium)
        .fixedSize()
        .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { textWidth = $0 }
    )
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 320))
    window.rootViewController = host
    window.makeKeyAndVisible()
    defer {
      window.isHidden = true
      window.rootViewController = nil
      BezierSwift.setMonospaceFont(nil)
    }

    try await self.waitForLayout { textWidth > 0 }
    let initialWidth = textWidth
    let replacement = try #require(UIFont(name: "HelveticaNeue", size: 14))
    BezierSwift.setMonospaceFont(replacement)
    try await self.waitForLayout { textWidth < initialWidth }

    BezierSwift.setMonospaceFont(nil)
    try await self.waitForLayout { textWidth == initialWidth }
  }

  private func waitForLayout(_ condition: () -> Bool) async throws {
    for _ in 0..<100 {
      if condition() { return }
      try await Task.sleep(for: .milliseconds(10))
    }
    try #require(condition())
  }
}
