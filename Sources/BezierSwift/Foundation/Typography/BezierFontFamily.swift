import CoreText
import os
import SwiftUI
import UIKit

final class BezierFontFamily: Sendable {
  static let standard = BezierFontFamily(isMonospaced: false)
  static let monospace = BezierFontFamily(isMonospaced: true)

  private let isMonospaced: Bool
  // Token fonts and text measurements can be requested off the main actor.
  private let overrideFont = OSAllocatedUnfairLock<UIFont?>(initialState: nil)

  private init(isMonospaced: Bool) {
    self.isMonospaced = isMonospaced
  }

  func customFont(size: CGFloat) -> UIFont? {
    guard let font = self.overrideFont.withLock({ $0 }) else { return nil }
    let sourceFont = font as CTFont
    var matrix = CTFontGetMatrix(sourceFont)
    // UIFont.withSize can return a cached object for repeated requests.
    return CTFontCreateWithFontDescriptor(CTFontCopyFontDescriptor(sourceFont), size, &matrix) as UIFont
  }

  func uiFont(size: CGFloat, weight: UIFont.Weight) -> UIFont {
    if let font = self.customFont(size: size) { return font }
    if self.isMonospaced { return .monospacedSystemFont(ofSize: size, weight: weight) }
    return .systemFont(ofSize: size, weight: weight)
  }

  func font(size: CGFloat, weight: BTFontWeight) -> Font {
    if let font = self.customFont(size: size) { return Font(font) }
    return .system(size: size, weight: weight.swiftUIWeight, design: self.isMonospaced ? .monospaced : .default)
  }

  func setFont(_ font: UIFont?) {
    self.overrideFont.withLock { $0 = font }
  }
}
