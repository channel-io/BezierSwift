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
    let replacementCodeFont = try #require(UIFont(name: "Menlo-Regular", size: 21))

    BezierSwift.setFont(brand)
    #expect(regular.uiFont == brand.withSize(regular.fontSize))
    #expect(bold.uiFont == brand.withSize(bold.fontSize))
    #expect(regular.font == Font(brand.withSize(regular.fontSize)))
    #expect(code.uiFont == codeDefault)

    BezierSwift.setMonospaceFont(codeFont)
    #expect(code.uiFont == codeFont.withSize(code.fontSize))
    #expect(regular.uiFont == brand.withSize(regular.fontSize))

    BezierSwift.setFont(replacement)
    #expect(BezierFont.bold14.uiFont == replacement.withSize(14))
    #expect(BezierButtonSize.large.uiFont == replacement.withSize(16))
    #expect(BezierTagSize.medium.typographyToken.uiFont == replacement.withSize(15))
    #expect(BezierBadgeSize.medium.typographyToken.font == Font(replacement.withSize(15)))
    #expect(BezierTagSize.medium.lineHeight == 18)
    #expect(BezierBadgeSize.medium.lineHeight == 18)
    #expect(regular.sizeAttributes()[.font] as? UIFont == replacement.withSize(regular.fontSize))
    #expect(code.uiFont == codeFont.withSize(code.fontSize))

    BezierSwift.setMonospaceFont(replacementCodeFont)
    #expect(code.uiFont == replacementCodeFont.withSize(code.fontSize))
    #expect(regular.uiFont == replacement.withSize(regular.fontSize))

    BezierSwift.setFont(nil)
    #expect(regular.uiFont == standardDefault)
    #expect(code.uiFont == replacementCodeFont.withSize(code.fontSize))

    BezierSwift.setMonospaceFont(nil)
    #expect(code.uiFont == codeDefault)
  }

  @Test func configuredFontsAreCreatedForEachLookup() throws {
    defer {
      BezierSwift.setFont(nil)
      BezierSwift.setMonospaceFont(nil)
    }

    let textFont = try #require(UIFont(name: "Georgia-Bold", size: 14))
    let codeFont = try #require(UIFont(name: "CourierNewPS-BoldMT", size: 14))
    BezierSwift.setFont(textFont)
    BezierSwift.setMonospaceFont(codeFont)

    let samples: [(BTSemanticToken, UIFont)] = [
      (.textMedium(), textFont),
      (.textXLarge(), textFont),
      (.codeMedium, codeFont),
      (.codeSmall, codeFont),
    ]

    for (token, registered) in samples {
      let first = token.uiFont
      let second = token.uiFont
      #expect(first !== registered)
      #expect(second !== first)
      #expect(first == registered.withSize(token.fontSize))
      #expect(second == first)
    }
  }

  @Test func previouslyResolvedTypographyKeepsItsFont() throws {
    defer { BezierSwift.setFont(nil) }

    let token = BTSemanticToken.textMedium()
    let brand = try #require(UIFont(name: "Georgia-Bold", size: 26))
    let component = BezierTextArea()
    let expected = brand.withSize(token.fontSize)

    BezierSwift.setFont(brand)
    let uiFont = token.uiFont
    let font = token.font
    let attributed = token.attributedString(component, text: "Sample")

    BezierSwift.setFont(nil)
    #expect(uiFont == expected)
    #expect(font == Font(expected))
    #expect(attributed.attribute(.font, at: 0, effectiveRange: nil) as? UIFont == expected)
    #expect(token.uiFont != expected)
  }

  @Test func existingUIKitTextUpdatesWhenAppearanceIsReapplied() throws {
    defer { BezierSwift.setFont(nil) }

    let area = BezierTextArea(placeholder: "Placeholder")
    area.text = "Text that is already displayed"
    let textView = try #require(area.subviews.compactMap { $0 as? UITextView }.first)
    let baseline = try #require(textView.textStorage.attribute(.font, at: 0, effectiveRange: nil) as? UIFont)
    let brand = try #require(UIFont(name: "Georgia-Bold", size: 26))
    let customFont = brand.withSize(baseline.pointSize)

    BezierSwift.setFont(brand)
    #expect(textView.textStorage.attribute(.font, at: 0, effectiveRange: nil) as? UIFont == baseline)

    let newArea = BezierTextArea()
    newArea.text = "Text displayed after registration"
    let newTextView = try #require(self.firstTextView(in: newArea))
    #expect(newTextView.textStorage.attribute(.font, at: 0, effectiveRange: nil) as? UIFont == customFont)

    area.componentTheme = .normal
    #expect(textView.textStorage.attribute(.font, at: 0, effectiveRange: nil) as? UIFont == customFont)
    #expect(area.text == "Text that is already displayed")

    BezierSwift.setFont(nil)
    #expect(textView.textStorage.attribute(.font, at: 0, effectiveRange: nil) as? UIFont == customFont)

    area.componentTheme = .normal
    #expect(textView.textStorage.attribute(.font, at: 0, effectiveRange: nil) as? UIFont == baseline)
  }

  @Test func swiftUIStyleResolvesTheFontWhenApplied() throws {
    defer { BezierSwift.setMonospaceFont(nil) }

    func styledText() -> some View {
      Text(String(repeating: "i", count: 20))
        .applyBezierFontStyle(.codeMedium)
        .fixedSize()
    }

    let host = UIHostingController(rootView: styledText())
    let availableSize = CGSize(width: 390, height: 320)
    let initialWidth = host.sizeThatFits(in: availableSize).width
    #expect(initialWidth > 0)
    let replacement = try #require(UIFont(name: "HelveticaNeue", size: 14))
    BezierSwift.setMonospaceFont(replacement)
    #expect(host.sizeThatFits(in: availableSize).width == initialWidth)

    host.rootView = styledText()
    #expect(host.sizeThatFits(in: availableSize).width < initialWidth)

    BezierSwift.setMonospaceFont(nil)
    host.rootView = styledText()
    #expect(host.sizeThatFits(in: availableSize).width == initialWidth)
  }

  @Test func reapplyingFontDuringCompositionKeepsTheTypingFontStable() throws {
    defer { BezierSwift.setFont(nil) }

    var value = "Start "
    let binding = Binding(get: { value }, set: { value = $0 })
    let host = UIHostingController(rootView: SUBezierTextArea(text: binding, placeholder: "Initial"))
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 320))
    window.rootViewController = host
    window.makeKeyAndVisible()
    defer {
      window.isHidden = true
      window.rootViewController = nil
    }
    window.layoutIfNeeded()

    let textView = try #require(self.firstTextView(in: host.view))
    try #require(textView.becomeFirstResponder())
    textView.selectedRange = NSRange(location: value.utf16.count, length: 0)
    let initialFont = try #require(textView.typingAttributes[.font] as? UIFont)
    let replacement = try #require(UIFont(name: "Georgia-Bold", size: 22))

    func reapplyStyle(placeholder: String) {
      host.rootView = SUBezierTextArea(text: binding, placeholder: placeholder)
      host.view.setNeedsLayout()
      host.view.layoutIfNeeded()
    }

    textView.setMarkedText("ㅎ", selectedRange: NSRange(location: 1, length: 0))
    try #require(textView.markedTextRange != nil)
    BezierSwift.setFont(replacement)
    reapplyStyle(placeholder: "Changed")
    #expect(textView.accessibilityLabel == "Changed")
    #expect(textView.markedTextRange != nil)
    #expect(textView.typingAttributes[.font] as? UIFont == initialFont)

    textView.setMarkedText("하", selectedRange: NSRange(location: 1, length: 0))
    BezierSwift.setFont(nil)
    reapplyStyle(placeholder: "Restored")
    #expect(textView.accessibilityLabel == "Restored")
    #expect(textView.markedTextRange != nil)

    textView.insertText("한")
    try #require(textView.text == "Start 한")
    #expect(textView.markedTextRange == nil)
    let committedFont = try #require(
      textView.textStorage.attribute(.font, at: textView.textStorage.length - 1, effectiveRange: nil) as? UIFont
    )
    // UIKit can substitute the Hangul fallback face when committing the character.
    #expect(committedFont.fontName != replacement.fontName)
  }

  private func firstTextView(in view: UIView) -> UITextView? {
    if let textView = view as? UITextView { return textView }
    return view.subviews.lazy.compactMap(self.firstTextView(in:)).first
  }
}
