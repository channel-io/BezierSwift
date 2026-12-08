//
//  BezierSwift.swift
//
//
//  Created by Jam on 2022/12/02.
//

import UIKit

public final class BezierSwift {
  public struct Config {
    fileprivate let hideKeyboardOnDialogDisplay: Bool
    
    public init(hideKeyboardOnDialogDisplay: Bool = true) {
      self.hideKeyboardOnDialogDisplay = hideKeyboardOnDialogDisplay
    }
  }
  
  static let shared = BezierSwift()
  
  private init() { }
  
  let toastViewModel = BezierToastViewModel()
  let dialogViewModel = BezierDialogViewModel()
  
  weak var bezierWindow: BezierWindow?
  var allowHitTest: Bool { self.dialogViewModel.item.isNotNil }
  var config = Config()
  
  fileprivate func hideKeyboard() {
    // NOTE: BezierDialog update 시 firstResponder 전달이 안돼서 키보드가 닫히지 않는 문제가 있습니다.
    // Keyboard 를 닫아 키보드 입력을 막기 위한 함수입니다. by Tom 2024.04.17
    if self.config.hideKeyboardOnDialogDisplay {
      DispatchQueue.main.async {
        self.bezierWindow?.windowScene?.keyWindow?.endEditing(true)
      }
    }
  }
}

extension BezierSwift {
  /// Register the standard font during app startup, before creating BezierSwift views.
  /// BezierSwift preserves the supplied face and uses each style's point size.
  /// Later calls affect subsequent typography lookups. Pass `nil` to restore the system font.
  /// The caller reapplies typography to any existing views that should use the new setting.
  @MainActor
  public static func setFont(_ font: UIFont?) {
    BezierFontFamily.standard.setFont(font)
  }

  /// Register the code font during app startup, before creating BezierSwift views.
  /// Later calls affect subsequent typography lookups. Pass `nil` to restore the system monospaced font.
  /// The caller reapplies typography to any existing views that should use the new setting.
  @MainActor
  public static func setMonospaceFont(_ font: UIFont?) {
    BezierFontFamily.monospace.setFont(font)
  }
}

extension BezierSwift {
  @MainActor
  public static func initializeWindow(
    windowScene: UIWindowScene,
    windowLevel: UIWindow.Level = .bezierSwift,
    config: Config = Config()
  ) -> UIWindow {
    guard let bezierWindow = BezierSwift.shared.bezierWindow else {
      let bezierWindow = BezierWindow(windowScene: windowScene, windowLevel: windowLevel)
      BezierSwift.shared.bezierWindow = bezierWindow
      BezierSwift.shared.config = config
      return bezierWindow
    }
    
    return bezierWindow
  }
}

extension BezierSwift {
  public static func showToast(
    preset: BezierToastPreset = .info,
    title: String,
    onDismiss: (() -> Void)? = nil
  ) {
    let presentation = BezierToastPresentation(content: .v3(preset: preset, title: title), onDismiss: onDismiss)
    BezierSwift.shared.toastViewModel.append(presentation)
  }

  public static func showLegacyToast(param: LegacyBezierToastParam) {
    let presentation = BezierToastPresentation(content: .legacy(param), position: param.toastPosition)
    BezierSwift.shared.toastViewModel.append(presentation)
  }

  public static func showLegacyToast(item: LegacyBezierToastItem) {
    let presentation = BezierToastPresentation(
      content: .legacy(item.param),
      position: item.param.toastPosition,
      onDismiss: item.onDismiss
    )
    BezierSwift.shared.toastViewModel.append(presentation)
  }
}

extension BezierSwift {
  public static func showDialog(param: BezierDialogParam) {
    BezierSwift.shared.dialogViewModel.update(item: BezierDialogItem(param: param))
    BezierSwift.shared.hideKeyboard()
  }
  
  public static func showDialog(item: BezierDialogItem) {
    BezierSwift.shared.dialogViewModel.update(item: item)
    BezierSwift.shared.hideKeyboard()
  }
  
  public static func dismissDialog(id: UUID) {
    BezierSwift.shared.dialogViewModel.dismiss(with: id)
  }
  
  public static func dismissDialog() {
    BezierSwift.shared.dialogViewModel.dismiss()
  }
}
