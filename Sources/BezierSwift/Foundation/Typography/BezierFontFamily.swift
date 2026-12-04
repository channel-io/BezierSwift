import Combine
import os
import SwiftUI
import UIKit

final class BezierFontFamily: ObservableObject {
  static let standard = BezierFontFamily(isMonospaced: false)
  static let monospace = BezierFontFamily(isMonospaced: true)

  let objectWillChange = ObservableObjectPublisher()

  private let isMonospaced: Bool
  // Token fonts and text measurements can be requested off the main actor.
  private let overrideFont = OSAllocatedUnfairLock<UIFont?>(initialState: nil)
  @MainActor private lazy var uiKitObservers = NSMapTable<UIView, UIKitObserver>.weakToStrongObjects()

  private init(isMonospaced: Bool) {
    self.isMonospaced = isMonospaced
  }

  func customFont(size: CGFloat) -> UIFont? {
    let font = self.overrideFont.withLock { $0 }
    return font?.withSize(size)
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

  @MainActor
  func setFont(_ font: UIFont?) {
    let changed = self.overrideFont.withLock { currentFont in
      guard currentFont != font else { return false }
      currentFont = font
      return true
    }
    guard changed else { return }

    self.objectWillChange.send()
    // A refresh can create other views, so take a snapshot before invoking observers.
    for observer in self.uiKitObservers.objectEnumerator()?.allObjects ?? [] {
      (observer as? UIKitObserver)?.refresh()
    }
  }

  @MainActor
  func observe<View: UIView>(_ view: View, refresh: @escaping (View) -> Void) {
    let observer = UIKitObserver { [weak view] in
      if let view { refresh(view) }
    }
    self.uiKitObservers.setObject(observer, forKey: view)
  }

  private final class UIKitObserver {
    let refresh: @MainActor () -> Void

    init(refresh: @escaping @MainActor () -> Void) {
      self.refresh = refresh
    }
  }
}
