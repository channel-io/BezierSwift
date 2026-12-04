//
//  BezierFont+Typography.swift
//
//
//  Created by Jam on 2022/12/02.
//

import SwiftUI

// MARK: - V1 UIKit Support

extension BezierFont {
  public func attributedString(
    _ component: BezierComponentable,
    text: String,
    semanticColor: SemanticColor,
    alignment: NSTextAlignment = .left,
    lineBreakMode: NSLineBreakMode = .byWordWrapping,
    hasTagProperty: Bool = false
  ) -> NSAttributedString {
    let color = semanticColor.palette(component)

    guard !hasTagProperty else {
      return text.applyBezierTagFont(
        component,
        normalFont: self,
        normalColor: semanticColor,
        boldFont: self.getPairedBoldFont,
        boldColor: semanticColor,
        alignment: alignment,
        lineBreakMode: lineBreakMode
      )
    }

    return text.applyBezierFont(
      height: self.lineHeight,
      font: self.uiFont,
      color: color,
      letterSpacing: self.letterSpacing,
      alignment: alignment,
      lineBreakMode: lineBreakMode
    )
  }

  public func attributedString(
    _ component: BezierComponentable,
    text: String,
    semanticColorToken: BCSemanticToken = .textNeutralDefault,
    alignment: NSTextAlignment = .left,
    lineBreakMode: NSLineBreakMode = .byWordWrapping,
    hasTagProperty: Bool = false
  ) -> NSAttributedString {
    let color = semanticColorToken.palette(component)

    guard !hasTagProperty else {
      return text.applyBezierTagFont(
        component,
        normalFont: self,
        normalColor: semanticColorToken,
        boldFont: self.getPairedBoldFont,
        boldColor: semanticColorToken,
        alignment: alignment,
        lineBreakMode: lineBreakMode
      )
    }

    return text.applyBezierFont(
      height: self.lineHeight,
      font: self.uiFont,
      color: color,
      letterSpacing: self.letterSpacing,
      alignment: alignment,
      lineBreakMode: lineBreakMode
    )
  }
}

// MARK: - V1 SwiftUI Support

extension View {
  public func applyBezierFontStyle(
    _ bezierFont: BezierFont,
    semanticColor: SemanticColor
  ) -> some View {
    self.applyBezierFontStyle(bezierFont, semanticColor)
  }

  public func applyBezierFontStyle(
    _ bezierFont: BezierFont,
    semanticColorToken: BCSemanticToken
  ) -> some View {
    self.applyBezierFontStyle(bezierFont, semanticColorToken)
  }

  public func applyBezierFontStyle(
    _ bezierFont: BezierFont,
    _ semanticColor: SemanticColorProtocol = BCSemanticToken.textNeutralDefault
  ) -> some View {
    self.modifier(BezierFontStyle(bezierFont: bezierFont, semanticColor: semanticColor))
  }
}

private struct BezierFontStyle: ViewModifier, Themeable {
  @Environment(\.colorScheme) var colorScheme
  @ObservedObject private var fontFamily = BezierFontFamily.standard

  let bezierFont: BezierFont
  let semanticColor: SemanticColorProtocol

  init(bezierFont: BezierFont, semanticColor: SemanticColorProtocol) {
    self.bezierFont = bezierFont
    self.semanticColor = semanticColor
  }

  func body(content: Content) -> some View {
    let lineSpacing = bezierFont.lineSpacing
    return content
      .font(self.fontFamily.font(size: bezierFont.fontSize, weight: bezierFont.weight))
      .lineSpacing(lineSpacing)
      .padding(.vertical, lineSpacing / 2)
      .foregroundColor(self.palette(self.semanticColor))
  }
}
