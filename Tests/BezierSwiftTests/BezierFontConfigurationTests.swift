import SwiftUI
import Testing
import UIKit
@testable import BezierSwift

@Suite(.serialized)
@MainActor
struct BezierFontConfigurationTests {
  @Test func fontFamiliesCanBeReplacedAndResetIndependently() throws {
    defer { BezierSwift.configureTypography(.init()) }

    let regular = BTSemanticToken.textMedium()
    let bold = BTSemanticToken.textMedium(weight: .bold)
    let code = BTSemanticToken.codeMedium
    let standardDefault = regular.uiFont
    let codeDefault = code.uiFont
    let brand = try #require(UIFont(name: "HelveticaNeue-Bold", size: 24))
    let replacement = try #require(UIFont(name: "Georgia", size: 22))
    let codeFont = try #require(UIFont(name: "CourierNewPS-BoldMT", size: 19))
    let replacementCodeFont = try #require(UIFont(name: "Menlo-Regular", size: 21))

    BezierSwift.configureTypography(.init(standard: brand.fontDescriptor))
    #expect(regular.uiFont == brand.withSize(regular.fontSize))
    #expect(bold.uiFont == brand.withSize(bold.fontSize))
    #expect(regular.font == Font(brand.withSize(regular.fontSize)))
    #expect(code.uiFont == codeDefault)

    BezierSwift.configureTypography(.init(standard: brand.fontDescriptor, monospace: codeFont.fontDescriptor))
    #expect(code.uiFont == codeFont.withSize(code.fontSize))
    #expect(regular.uiFont == brand.withSize(regular.fontSize))

    BezierSwift.configureTypography(.init(standard: replacement.fontDescriptor, monospace: codeFont.fontDescriptor))
    #expect(BezierFont.bold14.uiFont == replacement.withSize(14))
    #expect(BezierButtonSize.large.uiFont == replacement.withSize(16))
    #expect(BezierTagSize.medium.typographyToken.uiFont == replacement.withSize(15))
    #expect(BezierBadgeSize.medium.typographyToken.font == Font(replacement.withSize(15)))
    #expect(BezierTagSize.medium.lineHeight == 18)
    #expect(BezierBadgeSize.medium.lineHeight == 18)
    #expect(regular.sizeAttributes()[.font] as? UIFont == replacement.withSize(regular.fontSize))
    #expect(code.uiFont == codeFont.withSize(code.fontSize))

    BezierSwift.configureTypography(.init(
      standard: replacement.fontDescriptor,
      monospace: replacementCodeFont.fontDescriptor
    ))
    #expect(code.uiFont == replacementCodeFont.withSize(code.fontSize))
    #expect(regular.uiFont == replacement.withSize(regular.fontSize))

    BezierSwift.configureTypography(.init(monospace: replacementCodeFont.fontDescriptor))
    #expect(regular.uiFont == standardDefault)
    #expect(code.uiFont == replacementCodeFont.withSize(code.fontSize))

    BezierSwift.configureTypography(.init(standard: brand.fontDescriptor))
    #expect(code.uiFont == codeDefault)
    #expect(regular.uiFont == brand.withSize(regular.fontSize))

    BezierSwift.configureTypography(.init())
    #expect(regular.uiFont == standardDefault)
    #expect(code.uiFont == codeDefault)
  }

  @Test func familyDescriptorFollowsTokenWeight() throws {
    defer { BezierSwift.configureTypography(.init()) }

    BezierSwift.configureTypography(.init(
      standard: UIFontDescriptor(fontAttributes: [.family: "Helvetica Neue"]),
      monospace: UIFontDescriptor(fontAttributes: [.family: "Courier New"])
    ))

    #expect(BTSemanticToken.textMedium().uiFont.fontName == "HelveticaNeue")
    #expect(BTSemanticToken.textMedium(weight: .bold).uiFont.fontName == "HelveticaNeue-Bold")
    #expect(BTSemanticToken.headingSmall.uiFont.fontName == "HelveticaNeue-Bold")
    #expect(BTSemanticToken.codeMedium.uiFont.fontName == "CourierNewPSMT")
    #expect(BezierFont.normal14.uiFont.fontName == "HelveticaNeue")
    #expect(BezierFont.bold14.uiFont.fontName == "HelveticaNeue-Bold")
    #expect(BezierButtonSize.large.uiFont.fontName == "HelveticaNeue-Medium")

    let bold = try #require(UIFont(name: "HelveticaNeue-Bold", size: BTSemanticToken.headingSmall.fontSize))
    #expect(BTSemanticToken.headingSmall.font == Font(bold))
  }

  @Test func configuredDescriptorsUseTokenSizes() throws {
    defer { BezierSwift.configureTypography(.init()) }

    let textDescriptor = UIFontDescriptor(name: "Georgia-Bold", size: 24)
    let codeDescriptor = UIFontDescriptor(name: "CourierNewPS-BoldMT", size: 19)
    BezierSwift.configureTypography(.init(standard: textDescriptor, monospace: codeDescriptor))

    let samples: [(BTSemanticToken, String)] = [
      (.textMedium(), "Georgia-Bold"),
      (.textXLarge(), "Georgia-Bold"),
      (.codeMedium, "CourierNewPS-BoldMT"),
      (.codeSmall, "CourierNewPS-BoldMT"),
    ]

    for (token, fontName) in samples {
      let font = token.uiFont
      let expected = try #require(UIFont(name: fontName, size: token.fontSize))
      #expect(font.fontName == expected.fontName)
      #expect(font.pointSize == token.fontSize)
      #expect(font.fontDescriptor.symbolicTraits.contains(.traitBold))
    }
  }

  @Test func previouslyResolvedTypographyKeepsItsFont() throws {
    defer { BezierSwift.configureTypography(.init()) }

    let token = BTSemanticToken.textMedium()
    let brand = try #require(UIFont(name: "Georgia-Bold", size: 26))
    let component = BezierTextArea()
    let expected = brand.withSize(token.fontSize)

    BezierSwift.configureTypography(.init(standard: brand.fontDescriptor))
    let uiFont = token.uiFont
    let font = token.font
    let attributed = token.attributedString(component, text: "Sample")

    BezierSwift.configureTypography(.init())
    #expect(uiFont == expected)
    #expect(font == Font(expected))
    #expect(attributed.attribute(.font, at: 0, effectiveRange: nil) as? UIFont == expected)
    #expect(token.uiFont != expected)
  }

  @Test func existingUIKitTextUpdatesWhenAppearanceIsReapplied() throws {
    defer { BezierSwift.configureTypography(.init()) }

    let area = BezierTextArea(placeholder: "Placeholder")
    area.text = "Text that is already displayed"
    let textView = try #require(area.subviews.compactMap { $0 as? UITextView }.first)
    let baseline = try #require(textView.textStorage.attribute(.font, at: 0, effectiveRange: nil) as? UIFont)
    let brand = try #require(UIFont(name: "Georgia-Bold", size: 26))
    let customFont = brand.withSize(baseline.pointSize)

    BezierSwift.configureTypography(.init(standard: brand.fontDescriptor))
    #expect(textView.textStorage.attribute(.font, at: 0, effectiveRange: nil) as? UIFont == baseline)

    let newArea = BezierTextArea()
    newArea.text = "Text displayed after registration"
    let newTextView = try #require(self.firstTextView(in: newArea))
    #expect(newTextView.textStorage.attribute(.font, at: 0, effectiveRange: nil) as? UIFont == customFont)

    area.componentTheme = .normal
    #expect(textView.textStorage.attribute(.font, at: 0, effectiveRange: nil) as? UIFont == customFont)
    #expect(area.text == "Text that is already displayed")

    BezierSwift.configureTypography(.init())
    #expect(textView.textStorage.attribute(.font, at: 0, effectiveRange: nil) as? UIFont == customFont)

    area.componentTheme = .normal
    #expect(textView.textStorage.attribute(.font, at: 0, effectiveRange: nil) as? UIFont == baseline)
  }

  @Test func swiftUIStyleResolvesTheFontWhenApplied() throws {
    defer { BezierSwift.configureTypography(.init()) }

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
    BezierSwift.configureTypography(.init(monospace: replacement.fontDescriptor))
    #expect(host.sizeThatFits(in: availableSize).width == initialWidth)

    host.rootView = styledText()
    #expect(host.sizeThatFits(in: availableSize).width < initialWidth)

    BezierSwift.configureTypography(.init())
    host.rootView = styledText()
    #expect(host.sizeThatFits(in: availableSize).width == initialWidth)
  }

  @Test func reapplyingFontDuringCompositionKeepsTheTypingFontStable() throws {
    defer { BezierSwift.configureTypography(.init()) }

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
    BezierSwift.configureTypography(.init(standard: replacement.fontDescriptor))
    reapplyStyle(placeholder: "Changed")
    #expect(textView.accessibilityLabel == "Changed")
    #expect(textView.markedTextRange != nil)
    #expect(textView.typingAttributes[.font] as? UIFont == initialFont)

    textView.setMarkedText("하", selectedRange: NSRange(location: 1, length: 0))
    BezierSwift.configureTypography(.init())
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
