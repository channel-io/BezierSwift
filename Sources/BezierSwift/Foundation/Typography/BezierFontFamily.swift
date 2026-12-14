import os
import SwiftUI
import UIKit

/// The font descriptors used by standard and code typography tokens.
public struct BezierTypographyConfiguration: Sendable {
  /// A nil descriptor uses the standard system font.
  public let standard: UIFontDescriptor?
  /// A nil descriptor uses the monospaced system font.
  public let monospace: UIFontDescriptor?

  public init(standard: UIFontDescriptor? = nil, monospace: UIFontDescriptor? = nil) {
    self.standard = standard
    self.monospace = monospace
  }
}

final class BezierFontFamily: Sendable {
  static let standard = BezierFontFamily(isMonospaced: false)
  static let monospace = BezierFontFamily(isMonospaced: true)

  // Token fonts and text measurements can be requested off the main actor.
  private static let configuration = OSAllocatedUnfairLock(initialState: BezierTypographyConfiguration())

  private let isMonospaced: Bool

  private init(isMonospaced: Bool) {
    self.isMonospaced = isMonospaced
  }

  func customFont(size: CGFloat) -> UIFont? {
    let descriptor = Self.configuration.withLock {
      self.isMonospaced ? $0.monospace : $0.standard
    }
    guard let descriptor else { return nil }
    return UIFont(descriptor: descriptor, size: size)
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

  static func configure(_ configuration: BezierTypographyConfiguration) {
    Self.configuration.withLock { $0 = configuration }
  }
}
