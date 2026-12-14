//
//  BezierConfirmModal.swift
//  BezierSwift
//

import UIKit

/// 되돌릴 수 없거나 영향이 큰 액션 실행 전 확인을 받는 모달 (UIKit). 제목·설명·버튼으로 구성되며, 표시는 `BezierModalViewController.confirm(...)`을 사용한다. SwiftUI에서는 `SUBezierConfirmModal`을 사용한다.
public final class BezierConfirmModal: UIView, BezierComponentable {
  // MARK: - BezierComponentable

  public var colorTheme: BezierColorTheme { .systemBezierColorTheme() }
  public var componentTheme: BezierComponentTheme = .normal {
    didSet {
      self.modalView.componentTheme = self.componentTheme
      self.confirmButton.componentTheme = self.componentTheme
      self.cancelButton?.componentTheme = self.componentTheme
      self.altButton?.componentTheme = self.componentTheme
      self.refreshAppearance()
    }
  }

  // MARK: - Public Properties

  /// 모달 상단에 표시하는 제목.
  ///
  /// `<b>`(강조)·`<u>`(밑줄)·`<br>`·`<br/>`·`<br />`(줄바꿈) 태그를 문자열에 그대로 섞어 쓸 수 있다. 다만 제목 typography는 이미 굵은 계열이라 `<b>`로 굵기가 더 달라지지는 않는다. 태그를 글자 그대로 보여주는 방법은 없다.
  public var title: String {
    didSet { self.refreshAppearance() }
  }

  // UIView.description(NSObject)과의 충돌을 피하기 위한 명명
  /// 제목 아래 표시하는 설명 텍스트. `nil`이면 숨겨진다.
  ///
  /// `<b>`(강조)·`<u>`(밑줄)·`<br>`·`<br/>`·`<br />`(줄바꿈) 태그를 문자열에 그대로 섞어 쓸 수 있다. 강조 구간에는 설명 typography의 bold 짝이 적용된다. 태그를 글자 그대로 보여주는 방법은 없다.
  public var descriptionText: String? {
    didSet { self.refreshAppearance() }
  }

  /// 주 액션(확인) 버튼. `type`에 따라 강조 색이 결정된다.
  public let confirmButton: BezierButton
  /// 취소 버튼. `cancelAction`을 지정하지 않으면 `nil`이다.
  public private(set) var cancelButton: BezierButton?
  /// 세로 배치에서 쓰는 세 번째 대체 액션 버튼. `.vertical(altAction:)`에 액션을 넘겼을 때만 존재한다.
  public private(set) var altButton: BezierButton?

  // MARK: - Subviews

  private let modalView = BezierModal()
  private let rootStackView = UIStackView()
  private let contentStackView = UIStackView()
  private let titleLabel = UILabel()
  private let descriptionLabel = UILabel()
  private let buttonStackView = UIStackView()

  // MARK: - Init

  /// 제목·설명·버튼 구성으로 확인 모달을 생성한다. `type`으로 확인 버튼의 강조를, `buttonLayout`으로 버튼 배치를 정하며, `cancelAction`이 `nil`이면 확인 단일 버튼이 된다.
  ///
  /// `title`·`description`에는 `<b>`(강조)·`<u>`(밑줄)·`<br>`·`<br/>`·`<br />`(줄바꿈) 태그를 섞어 쓸 수 있다. 자세한 내용은 `title` 프로퍼티에 있다.
  public init(
    title: String,
    description: String? = nil,
    customContent: UIView? = nil,
    type: BezierConfirmModalType = .default,
    buttonLayout: BezierConfirmModalButtonLayout = .horizontal,
    confirmAction: BezierConfirmModalAction,
    cancelAction: BezierConfirmModalAction?
  ) {
    self.title = title
    self.descriptionText = description
    self.confirmButton = BezierButton(
      size: BezierConfirmModalSpec.buttonSize,
      variant: BezierConfirmModalSpec.buttonVariant,
      semantic: type.confirmButtonSemantic
    )
    self.cancelButton = cancelAction.map { _ in
      BezierButton(
        size: BezierConfirmModalSpec.buttonSize,
        variant: BezierConfirmModalSpec.buttonVariant,
        semantic: BezierConfirmModalSpec.cancelSemantic
      )
    }

    var altAction: BezierConfirmModalAction?
    if case .vertical(let action) = buttonLayout {
      altAction = action
    }
    // 취소 없는 1버튼(acknowledge) 케이스는 altAction 조합이 무효 (Figma showCancel 유효 조합 규칙)
    if cancelAction == nil, altAction != nil {
      assertionFailure("cancelAction 없이 altAction을 사용할 수 없습니다")
      altAction = nil
    }
    self.altButton = altAction.map { _ in
      BezierButton(
        size: BezierConfirmModalSpec.buttonSize,
        variant: BezierConfirmModalSpec.buttonVariant,
        semantic: BezierConfirmModalSpec.cancelSemantic
      )
    }

    super.init(frame: .zero)
    self.setUp(
      customContent: customContent,
      buttonLayout: buttonLayout,
      confirmAction: confirmAction,
      altAction: altAction,
      cancelAction: cancelAction
    )
  }

  public required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  // MARK: - Setup

  private func setUp(
    customContent: UIView?,
    buttonLayout: BezierConfirmModalButtonLayout,
    confirmAction: BezierConfirmModalAction,
    altAction: BezierConfirmModalAction?,
    cancelAction: BezierConfirmModalAction?
  ) {
    self.translatesAutoresizingMaskIntoConstraints = false
    self.rootStackView.translatesAutoresizingMaskIntoConstraints = false

    self.rootStackView.axis = .vertical
    self.rootStackView.alignment = .fill
    self.rootStackView.spacing = 0

    self.contentStackView.axis = .vertical
    self.contentStackView.alignment = .fill
    self.contentStackView.spacing = BezierConfirmModalSpec.contentSpacing

    self.titleLabel.numberOfLines = 0
    self.descriptionLabel.numberOfLines = 0
    self.titleLabel.setContentCompressionResistancePriority(UILayoutPriority(997), for: .vertical)
    self.descriptionLabel.setContentCompressionResistancePriority(UILayoutPriority(997), for: .vertical)
    self.titleLabel.setContentHuggingPriority(UILayoutPriority(995), for: .vertical)
    self.descriptionLabel.setContentHuggingPriority(UILayoutPriority(995), for: .vertical)

    self.contentStackView.addArrangedSubview(self.titleLabel)
    self.contentStackView.addArrangedSubview(self.descriptionLabel)

    self.setUpButtons(
      buttonLayout: buttonLayout,
      confirmAction: confirmAction,
      altAction: altAction,
      cancelAction: cancelAction
    )

    self.rootStackView.addArrangedSubview(self.contentStackView)
    if let customContent {
      let customContentContainer = self.makeClippingContainer(for: customContent)
      self.rootStackView.addArrangedSubview(customContentContainer)
      self.rootStackView.setCustomSpacing(
        BezierConfirmModalSpec.contentBottomPadding,
        after: self.contentStackView
      )
      self.rootStackView.setCustomSpacing(
        BezierConfirmModalSpec.buttonsTopPadding,
        after: customContentContainer
      )
    } else {
      self.rootStackView.setCustomSpacing(
        BezierConfirmModalSpec.contentBottomPadding + BezierConfirmModalSpec.buttonsTopPadding,
        after: self.contentStackView
      )
    }
    self.rootStackView.addArrangedSubview(self.buttonStackView)

    self.addSubview(self.modalView)
    self.modalView.contentView.addSubview(self.rootStackView)

    NSLayoutConstraint.activate([
      self.modalView.topAnchor.constraint(equalTo: self.topAnchor),
      self.modalView.bottomAnchor.constraint(equalTo: self.bottomAnchor),
      self.modalView.leadingAnchor.constraint(equalTo: self.leadingAnchor),
      self.modalView.trailingAnchor.constraint(equalTo: self.trailingAnchor),
      self.rootStackView.topAnchor.constraint(equalTo: self.modalView.contentView.topAnchor),
      self.rootStackView.bottomAnchor.constraint(equalTo: self.modalView.contentView.bottomAnchor),
      self.rootStackView.leadingAnchor.constraint(equalTo: self.modalView.contentView.leadingAnchor),
      self.rootStackView.trailingAnchor.constraint(equalTo: self.modalView.contentView.trailingAnchor),
    ])

    self.refreshAppearance()
  }

  private func makeClippingContainer(for content: UIView) -> UIView {
    let container = UIView()
    container.clipsToBounds = true
    content.translatesAutoresizingMaskIntoConstraints = false
    container.addSubview(content)

    let bottomConstraint = content.bottomAnchor.constraint(equalTo: container.bottomAnchor)
    bottomConstraint.priority = UILayoutPriority(996)
    NSLayoutConstraint.activate([
      content.topAnchor.constraint(equalTo: container.topAnchor),
      content.leadingAnchor.constraint(equalTo: container.leadingAnchor),
      content.trailingAnchor.constraint(equalTo: container.trailingAnchor),
      bottomConstraint,
    ])
    return container
  }

  private func setUpButtons(
    buttonLayout: BezierConfirmModalButtonLayout,
    confirmAction: BezierConfirmModalAction,
    altAction: BezierConfirmModalAction?,
    cancelAction: BezierConfirmModalAction?
  ) {
    let buttons: [BezierButton]
    switch buttonLayout {
    case .vertical:
      self.buttonStackView.axis = .vertical
      self.buttonStackView.spacing = BezierConfirmModalSpec.verticalButtonSpacing
      self.buttonStackView.distribution = .fill
      buttons = [self.confirmButton, self.altButton, self.cancelButton].compactMap { $0 }

    case .horizontal:
      self.buttonStackView.axis = .horizontal
      self.buttonStackView.spacing = BezierConfirmModalSpec.horizontalButtonSpacing
      self.buttonStackView.distribution = .fillEqually
      buttons = [self.cancelButton, self.confirmButton].compactMap { $0 }
    }

    if !self.buttonStackView.arrangedSubviews.elementsEqual(buttons, by: { $0 === $1 }) {
      self.buttonStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
      buttons.forEach(self.buttonStackView.addArrangedSubview)
    }

    self.updateAction(confirmAction, on: self.confirmButton)

    if let cancelAction, let cancelButton = self.cancelButton {
      self.updateAction(cancelAction, on: cancelButton)
    }

    if let altAction, let altButton = self.altButton {
      self.updateAction(altAction, on: altButton)
    }
  }

  private func updateAction(_ action: BezierConfirmModalAction, on button: BezierButton) {
    let identifier = UIAction.Identifier("BezierConfirmModal.action")
    button.title = action.title
    button.removeAction(identifiedBy: identifier, for: .touchUpInside)
    button.addAction(UIAction(identifier: identifier) { _ in action.handler() }, for: .touchUpInside)
  }

  func update(
    title: String,
    description: String?,
    type: BezierConfirmModalType,
    buttonLayout: BezierConfirmModalButtonLayout,
    confirmAction: BezierConfirmModalAction,
    cancelAction: BezierConfirmModalAction?
  ) {
    self.title = title
    self.descriptionText = description
    self.confirmButton.semantic = type.confirmButtonSemantic

    var altAction: BezierConfirmModalAction?
    if case .vertical(let action) = buttonLayout { altAction = action }
    if cancelAction == nil, altAction != nil {
      assertionFailure("cancelAction 없이 altAction을 사용할 수 없습니다")
      altAction = nil
    }

    if cancelAction == nil {
      self.cancelButton = nil
    } else if self.cancelButton == nil {
      self.cancelButton = self.makeSecondaryButton()
    }
    if altAction == nil {
      self.altButton = nil
    } else if self.altButton == nil {
      self.altButton = self.makeSecondaryButton()
    }

    self.setUpButtons(
      buttonLayout: buttonLayout, confirmAction: confirmAction,
      altAction: altAction, cancelAction: cancelAction
    )
  }

  private func makeSecondaryButton() -> BezierButton {
    let button = BezierButton(
      size: BezierConfirmModalSpec.buttonSize,
      variant: BezierConfirmModalSpec.buttonVariant,
      semantic: BezierConfirmModalSpec.cancelSemantic
    )
    button.componentTheme = self.componentTheme
    return button
  }

  // MARK: - Layout Update

  public override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
    super.traitCollectionDidChange(previousTraitCollection)
    self.refreshAppearance()
  }

  // MARK: - Refresh

  private func refreshAppearance() {
    self.titleLabel.attributedText = BezierConfirmModalSpec.titleTypography.attributedString(
      self,
      text: self.title,
      semanticColorToken: BezierConfirmModalSpec.textColorToken,
      alignment: .center,
      hasTagProperty: true
    )

    if let descriptionText = self.descriptionText {
      self.descriptionLabel.isHidden = false
      self.descriptionLabel.attributedText = BezierConfirmModalSpec.descriptionTypography.attributedString(
        self,
        text: descriptionText,
        semanticColorToken: BezierConfirmModalSpec.textColorToken,
        alignment: .center,
        hasTagProperty: true
      )
    } else {
      self.descriptionLabel.isHidden = true
      self.descriptionLabel.attributedText = nil
    }
  }
}

extension BezierConfirmModal: BezierModalActionAreaProviding {
  var actionAreaRect: CGRect? {
    let buttonsRect = self.convert(self.buttonStackView.bounds, from: self.buttonStackView)
    return CGRect(x: 0, y: buttonsRect.minY, width: self.bounds.width, height: self.bounds.maxY - buttonsRect.minY)
  }
}
