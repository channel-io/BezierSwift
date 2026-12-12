//
//  BezierModalVerticalLayout.swift
//  BezierSwift
//

import UIKit

protocol BezierModalActionAreaProviding: UIView {
  var actionAreaRect: CGRect? { get }
}

enum BezierModalVerticalLayout {
  static let focusPadding: CGFloat = 8

  static func originY(
    modalHeight: CGFloat,
    preferredCenterY: CGFloat,
    availableTop: CGFloat,
    availableBottom: CGFloat,
    focusRect: CGRect?,
    actionRect: CGRect?
  ) -> CGFloat {
    let preferredY = preferredCenterY - modalHeight / 2
    let availableHeight = max(0, availableBottom - availableTop)

    let required: (minY: CGFloat, maxY: CGFloat)
    if modalHeight <= availableHeight {
      required = (0, modalHeight)
    } else if let span = self.overflowSpan(
      focusRect: focusRect, actionRect: actionRect, availableHeight: availableHeight
    ) {
      required = span
    } else {
      return preferredY
    }

    let lower = availableTop - required.minY
    let upper = availableBottom - required.maxY
    guard lower <= upper else { return actionRect == nil ? lower : upper }
    return min(max(preferredY, lower), upper)
  }

  private static func overflowSpan(
    focusRect: CGRect?,
    actionRect: CGRect?,
    availableHeight: CGFloat
  ) -> (minY: CGFloat, maxY: CGFloat)? {
    let focus = focusRect.map { (minY: $0.minY - self.focusPadding, maxY: $0.maxY + self.focusPadding) }
    let action = actionRect.map { (minY: $0.minY, maxY: $0.maxY) }

    switch (focus, action) {
    case let (focus?, action?):
      let union = (minY: min(focus.minY, action.minY), maxY: max(focus.maxY, action.maxY))
      if union.maxY - union.minY <= availableHeight { return union }
      return (minY: max(focus.minY, action.maxY - availableHeight), maxY: action.maxY)
    case let (focus?, nil):
      return focus
    case let (nil, action?):
      return action
    case (nil, nil):
      return nil
    }
  }
}
