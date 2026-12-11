//
//  BezierModalVerticalLayout.swift
//  BezierSwift
//

import UIKit

/// 모달 카드 안에서 항상 보여야 하는 영역을 알려, 키보드로 공간이 부족할 때 위치 계산에 반영되게 하는 계약.
protocol BezierModalActionAreaProviding: UIView {
  /// 모달 자신의 좌표계 기준으로, 공간이 부족해도 가려지면 안 되는 하단 액션 영역.
  var actionAreaRect: CGRect? { get }
}

enum BezierModalVerticalLayout {
  static let focusPadding: CGFloat = 8

  /// 모달 카드의 top(y) 좌표를 구한다.
  ///
  /// 카드가 사용 가능한 높이에 들어가면 선호 중심에 최대한 가깝게 두되 영역 안으로 clamp한다.
  /// 들어가지 않으면 액션 영역을 먼저 고정하고 남는 높이에 포커스 영역을 맞추며, 둘 다 없으면 선호 중심에 맞춘다.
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
    guard lower <= upper else { return lower }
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
