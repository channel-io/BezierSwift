//
//  SUBezierConfirmModal.swift
//  BezierSwift
//

import SwiftUI

/// 되돌릴 수 없거나 영향이 큰 액션 실행 전 확인을 받는 모달 (SwiftUI). 제목·설명·버튼으로 구성된다. UIKit에서는 `BezierConfirmModal`을 사용한다.
public struct SUBezierConfirmModal<CustomContent: View>: View {
  @ObservedObject private var fontFamily = BezierFontFamily.standard

  private let title: String
  private let description: String?
  private let type: BezierConfirmModalType
  private let buttonLayout: BezierConfirmModalButtonLayout
  private let confirmAction: BezierConfirmModalAction
  private let cancelAction: BezierConfirmModalAction?
  private let customContent: CustomContent?

  /// 제목·설명·버튼 구성과 함께 추가 커스텀 콘텐츠를 `@ViewBuilder`로 받아 확인 모달을 생성한다.
  ///
  /// `title`·`description`에는 `<b>`(강조)·`<u>`(밑줄)·`<br>`·`<br/>`·`<br />`(줄바꿈) 태그를 섞어 쓸 수 있다. 강조 구간에는 해당 typography의 bold 짝이 적용된다 — 제목은 이미 굵은 계열이라 변화가 없다. 태그를 글자 그대로 보여주는 방법은 없다.
  public init(
    title: String,
    description: String? = nil,
    type: BezierConfirmModalType = .default,
    buttonLayout: BezierConfirmModalButtonLayout = .horizontal,
    confirmAction: BezierConfirmModalAction,
    cancelAction: BezierConfirmModalAction?,
    @ViewBuilder customContent: () -> CustomContent
  ) {
    self.init(
      title: title,
      description: description,
      type: type,
      buttonLayout: buttonLayout,
      confirmAction: confirmAction,
      cancelAction: cancelAction,
      customContent: customContent()
    )
  }

  private init(
    title: String,
    description: String?,
    type: BezierConfirmModalType,
    buttonLayout: BezierConfirmModalButtonLayout,
    confirmAction: BezierConfirmModalAction,
    cancelAction: BezierConfirmModalAction?,
    customContent: CustomContent?
  ) {
    self.title = title
    self.description = description
    self.type = type

    var sanitizedLayout = buttonLayout
    // 취소 없는 1버튼(acknowledge) 케이스는 altAction 조합이 무효 (Figma showCancel 유효 조합 규칙)
    if cancelAction == nil, case .vertical(let altAction) = buttonLayout, altAction != nil {
      assertionFailure("cancelAction 없이 altAction을 사용할 수 없습니다")
      sanitizedLayout = .vertical(altAction: nil)
    }
    self.buttonLayout = sanitizedLayout

    self.confirmAction = confirmAction
    self.cancelAction = cancelAction
    self.customContent = customContent
  }

  public var body: some View {
    SUBezierModal {
      VStack(spacing: 0) {
        VStack(spacing: BezierConfirmModalSpec.contentSpacing) {
          self.styledText(self.title, typography: BezierConfirmModalSpec.titleTypography)

          if let description = self.description {
            self.styledText(description, typography: BezierConfirmModalSpec.descriptionTypography)
          }
        }
        .padding(.bottom, BezierConfirmModalSpec.contentBottomPadding)

        if let customContent = self.customContent {
          customContent
            .frame(maxWidth: .infinity)
        }

        self.buttons
          .padding(.top, BezierConfirmModalSpec.buttonsTopPadding)
      }
    }
  }

  @ViewBuilder
  private var buttons: some View {
    switch self.buttonLayout {
    case .vertical(let altAction):
      VStack(spacing: BezierConfirmModalSpec.verticalButtonSpacing) {
        self.button(for: self.confirmAction, semantic: self.type.confirmButtonSemantic)
        if let altAction {
          self.button(for: altAction, semantic: BezierConfirmModalSpec.cancelSemantic)
        }
        if let cancelAction = self.cancelAction {
          self.button(for: cancelAction, semantic: BezierConfirmModalSpec.cancelSemantic)
        }
      }

    case .horizontal:
      HStack(spacing: BezierConfirmModalSpec.horizontalButtonSpacing) {
        if let cancelAction = self.cancelAction {
          self.button(for: cancelAction, semantic: BezierConfirmModalSpec.cancelSemantic)
        }
        self.button(for: self.confirmAction, semantic: self.type.confirmButtonSemantic)
      }
    }
  }

  private func button(
    for action: BezierConfirmModalAction,
    semantic: BezierButtonSemantic
  ) -> some View {
    SUBezierButton(
      size: BezierConfirmModalSpec.buttonSize,
      variant: BezierConfirmModalSpec.buttonVariant,
      semantic: semantic,
      title: action.title,
      isFillWidth: true,
      action: action.handler
    )
  }

  private func styledText(_ raw: String, typography: BTSemanticToken) -> some View {
    let bold = typography.boldPair
    let boldFont = self.fontFamily.font(size: bold.fontSize, weight: bold.resolvedWeight)
    return raw.bezierTagRuns()
      .reduce(Text("")) { accumulated, run in
        var text = Text(run.text)
        if run.isBold {
          text = text.font(boldFont)
        }
        if run.isUnderlined {
          text = text.underline()
        }
        return accumulated + text
      }
      .applyBezierFontStyle(typography, semanticColorToken: BezierConfirmModalSpec.textColorToken)
      .multilineTextAlignment(.center)
      .frame(maxWidth: .infinity)
  }
}

extension SUBezierConfirmModal where CustomContent == EmptyView {
  /// 커스텀 콘텐츠 없이 제목·설명·버튼만으로 확인 모달을 생성하는 편의 이니셜라이저.
  ///
  /// `title`·`description`에는 `<b>`(강조)·`<u>`(밑줄)·`<br>`·`<br/>`·`<br />`(줄바꿈) 태그를 섞어 쓸 수 있다. 강조 구간에는 해당 typography의 bold 짝이 적용된다 — 제목은 이미 굵은 계열이라 변화가 없다. 태그를 글자 그대로 보여주는 방법은 없다.
  public init(
    title: String,
    description: String? = nil,
    type: BezierConfirmModalType = .default,
    buttonLayout: BezierConfirmModalButtonLayout = .horizontal,
    confirmAction: BezierConfirmModalAction,
    cancelAction: BezierConfirmModalAction?
  ) {
    self.init(
      title: title,
      description: description,
      type: type,
      buttonLayout: buttonLayout,
      confirmAction: confirmAction,
      cancelAction: cancelAction,
      customContent: nil
    )
  }
}

struct SUBezierConfirmModal_Previews: PreviewProvider {
  static var previews: some View {
    ZStack {
      Color(uiColor: .systemGroupedBackground).ignoresSafeArea()
      ScrollView {
        VStack(spacing: 24) {
          SUBezierConfirmModal(
            title: "Dialog Title",
            description: "Description text goes here.",
            confirmAction: BezierConfirmModalAction(title: "Confirm"),
            cancelAction: BezierConfirmModalAction(title: "Cancel")
          )
          SUBezierConfirmModal(
            title: "Dialog Title",
            description: "Description text goes here.",
            type: .destructive,
            buttonLayout: .vertical(altAction: nil),
            confirmAction: BezierConfirmModalAction(title: "Delete"),
            cancelAction: BezierConfirmModalAction(title: "Cancel")
          )
          SUBezierConfirmModal(
            title: "Dialog Title",
            description: "Description text goes here.",
            buttonLayout: .vertical(altAction: BezierConfirmModalAction(title: "Alt Action")),
            confirmAction: BezierConfirmModalAction(title: "Confirm"),
            cancelAction: BezierConfirmModalAction(title: "Cancel")
          )
          SUBezierConfirmModal(
            title: "Dialog Title",
            description: "Description text goes here.",
            confirmAction: BezierConfirmModalAction(title: "OK"),
            cancelAction: nil
          )
        }
        .padding(.vertical, 24)
      }
    }
  }
}
