//
//  BTSemanticToken+Typography.swift
//  BezierSwift
//

import SwiftUI

// MARK: - V3 SwiftUI Support

extension View {
  public func applyBezierFontStyle(
    _ token: BTSemanticToken,
    semanticColorToken: BCSemanticToken
  ) -> some View {
    self.modifier(BezierTypographyStyle(token: token, semanticColor: semanticColorToken))
  }

  public func applyBezierFontStyle(
    _ token: BTSemanticToken,
    semanticColor: SemanticColor
  ) -> some View {
    self.modifier(BezierTypographyStyle(token: token, semanticColor: semanticColor))
  }

  public func applyBezierFontStyle(
    _ token: BTSemanticToken,
    _ semanticColor: SemanticColorProtocol = BCSemanticToken.textNeutralDefault
  ) -> some View {
    self.modifier(BezierTypographyStyle(token: token, semanticColor: semanticColor))
  }
}

private struct BezierTypographyStyle: ViewModifier, Themeable {
  @Environment(\.colorScheme) var colorScheme

  let semanticColor: SemanticColorProtocol
  private let font: Font
  private let lineSpacing: CGFloat
  private let letterSpacing: CGFloat

  init(token: BTSemanticToken, semanticColor: SemanticColorProtocol) {
    self.semanticColor = semanticColor
    self.font = token.font
    self.lineSpacing = token.lineSpacing
    self.letterSpacing = token.letterSpacing
  }

  func body(content: Content) -> some View {
    content
      .font(self.font)
      .lineSpacing(self.lineSpacing)
      .padding(.vertical, self.lineSpacing / 2)
      .tracking(self.letterSpacing)
      .foregroundColor(self.palette(self.semanticColor))
  }
}

// MARK: - V3 UIKit Support

extension BTSemanticToken {
  public func attributedString(
    _ component: BezierComponentable,
    text: String,
    semanticColorToken: BCSemanticToken = .textNeutralDefault,
    alignment: NSTextAlignment = .left,
    lineBreakMode: NSLineBreakMode = .byWordWrapping,
    hasTagProperty: Bool = false
  ) -> NSAttributedString {
    guard !hasTagProperty else {
      return text.applyBezierTagFont(
        component,
        normalToken: self,
        normalColor: semanticColorToken,
        boldToken: self.boldPair,
        boldColor: semanticColorToken,
        alignment: alignment,
        lineBreakMode: lineBreakMode
      )
    }

    return text.applyBezierFont(
      height: self.lineHeight,
      font: self.uiFont,
      color: semanticColorToken.palette(component),
      letterSpacing: self.letterSpacing,
      alignment: alignment,
      lineBreakMode: lineBreakMode
    )
  }

  public func attributedString(
    _ component: BezierComponentable,
    text: String,
    semanticColor: SemanticColor,
    alignment: NSTextAlignment = .left,
    lineBreakMode: NSLineBreakMode = .byWordWrapping,
    hasTagProperty: Bool = false
  ) -> NSAttributedString {
    guard !hasTagProperty else {
      return text.applyBezierTagFont(
        component,
        normalToken: self,
        normalColor: semanticColor,
        boldToken: self.boldPair,
        boldColor: semanticColor,
        alignment: alignment,
        lineBreakMode: lineBreakMode
      )
    }

    return text.applyBezierFont(
      height: self.lineHeight,
      font: self.uiFont,
      color: semanticColor.palette(component),
      letterSpacing: self.letterSpacing,
      alignment: alignment,
      lineBreakMode: lineBreakMode
    )
  }

  public func attributes(
    _ component: BezierComponentable,
    semanticColorToken: BCSemanticToken = .textNeutralDefault,
    alignment: NSTextAlignment = .left,
    lineBreakMode: NSLineBreakMode = .byWordWrapping
  ) -> [NSAttributedString.Key: Any] {
    let font = self.uiFont
    let paragraphStyle = self.makeParagraphStyle(alignment: alignment, lineBreakMode: lineBreakMode)
    let baselineOffset = (paragraphStyle.minimumLineHeight - font.lineHeight) / 4

    return [
      .foregroundColor: semanticColorToken.palette(component),
      .font: font,
      .kern: self.letterSpacing,
      .paragraphStyle: paragraphStyle,
      .baselineOffset: baselineOffset,
    ]
  }

  public func sizeAttributes(
    alignment: NSTextAlignment = .left,
    lineBreakMode: NSLineBreakMode = .byWordWrapping
  ) -> [NSAttributedString.Key: Any] {
    self.sizeAttributes(font: self.uiFont, alignment: alignment, lineBreakMode: lineBreakMode)
  }

  func sizeAttributes(
    font: UIFont,
    alignment: NSTextAlignment = .left,
    lineBreakMode: NSLineBreakMode = .byWordWrapping
  ) -> [NSAttributedString.Key: Any] {
    let paragraphStyle = self.makeParagraphStyle(alignment: alignment, lineBreakMode: lineBreakMode)
    let baselineOffset = (paragraphStyle.minimumLineHeight - font.lineHeight) / 4

    return [
      .font: font,
      .kern: self.letterSpacing,
      .paragraphStyle: paragraphStyle,
      .baselineOffset: baselineOffset,
    ]
  }

  func makeParagraphStyle(
    alignment: NSTextAlignment,
    lineBreakMode: NSLineBreakMode
  ) -> NSMutableParagraphStyle {
    let paragraphStyle = NSMutableParagraphStyle()
    paragraphStyle.lineBreakMode = lineBreakMode
    paragraphStyle.alignment = alignment
    paragraphStyle.minimumLineHeight = self.lineHeight

    if lineBreakMode == .byWordWrapping {
      paragraphStyle.lineBreakStrategy = .hangulWordPriority
    }

    return paragraphStyle
  }
}
