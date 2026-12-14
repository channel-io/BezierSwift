//
//  BezierModalViewController.swift
//  BezierSwift
//

import UIKit

// Figma에 dim/프레젠테이션 스펙이 없어 BezierModalSpec(SPEC.md 매핑)과 분리한 협의 상수
enum BezierModalPresentationConstant {
  static let dimToken: BCSemanticToken = .dimAbsoluteBlackDefault
  static let horizontalMargin: CGFloat = 40
  static let expandedWidth: CGFloat = BezierModalSpec.maxWidth
  // BezierModal 내장 width 320 제약을 1만큼 이겨서 카드를 최대로 확장하고,
  // required인 좌우 마진이 좁은 화면에서 이를 깎아 폭 = min(화면너비 − 80, 480)이 되게 한다
  static let widthExpansionPriority = UILayoutPriority(BezierModal.widthConstraintPriority.rawValue + 1)
}

/// `BezierModal` 카드를 화면 중앙에 dim 배경과 함께 띄우는 프레젠테이션 컨트롤러. `present(_:animated:)`로 표시한다.
///
/// 카드 높이는 콘텐츠 높이를 따라 늘고 줄며, safe area 높이를 넘지 않는다. 스크롤뷰의 스크롤 영역(`contentSize`)은 콘텐츠 높이에 들어가지 않으므로, 스크롤뷰를 담을 때는 스크롤뷰의 높이를 직접 정한다.
public final class BezierModalViewController: UIViewController, BezierComponentable {
  // MARK: - BezierComponentable

  public var colorTheme: BezierColorTheme { .systemBezierColorTheme() }
  public var componentTheme: BezierComponentTheme = .normal {
    didSet { self.refreshAppearance() }
  }

  // MARK: - Public Properties

  /// 화면에 띄우는 모달 뷰. `BezierModal` 또는 그 카드를 감싼 뷰가 들어간다.
  public let modalView: UIView

  // MARK: - Subviews

  private let dimView = BezierModalDimView()
  private var centerYConstraint: NSLayoutConstraint?
  private var keyboardHeight: CGFloat = 0

  // MARK: - Init

  /// 이미 구성된 모달 뷰를 그대로 받아 표시하는 이니셜라이저. dim 배경·중앙 정렬·crossDissolve 전환이 함께 설정된다.
  public init(modalView: UIView) {
    self.modalView = modalView
    super.init(nibName: nil, bundle: nil)
    self.modalPresentationStyle = .overFullScreen
    self.modalTransitionStyle = .crossDissolve
  }

  /// 임의의 콘텐츠 뷰를 기본 `BezierModal` 카드로 감싸 표시하는 편의 이니셜라이저.
  public convenience init(contentView: UIView) {
    let modal = BezierModal()
    contentView.translatesAutoresizingMaskIntoConstraints = false
    modal.contentView.addSubview(contentView)
    NSLayoutConstraint.activate([
      contentView.topAnchor.constraint(equalTo: modal.contentView.topAnchor),
      contentView.bottomAnchor.constraint(equalTo: modal.contentView.bottomAnchor),
      contentView.leadingAnchor.constraint(equalTo: modal.contentView.leadingAnchor),
      contentView.trailingAnchor.constraint(equalTo: modal.contentView.trailingAnchor),
    ])
    self.init(modalView: modal)
  }

  public required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  // MARK: - View Cycles

  public override func viewDidLoad() {
    super.viewDidLoad()
    self.setUp()
    self.observeKeyboard()
  }

  public override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    self.syncKeyboardHeightFromLayoutGuide()
  }

  public override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    self.applyCenterYOffset(self.makeCenterYOffset())
  }

  public override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
    super.traitCollectionDidChange(previousTraitCollection)
    self.refreshAppearance()
  }

  // MARK: - Setup

  private func setUp() {
    self.view.backgroundColor = .clear
    // overFullScreen은 배경 계층이 유지되어 VoiceOver가 뒤 화면에 포커스할 수 있다
    self.view.accessibilityViewIsModal = true

    self.dimView.translatesAutoresizingMaskIntoConstraints = false
    self.modalView.translatesAutoresizingMaskIntoConstraints = false

    self.dimView.onLayout = { [weak self] in
      guard let self else { return }
      self.applyCenterYOffset(self.makeCenterYOffset())
    }

    self.view.addSubview(self.dimView)
    self.dimView.addSubview(self.modalView)

    let centerYConstraint = self.modalView.centerYAnchor.constraint(equalTo: self.view.centerYAnchor)
    self.centerYConstraint = centerYConstraint

    let widthExpansionConstraint = self.modalView.widthAnchor.constraint(
      equalToConstant: BezierModalPresentationConstant.expandedWidth
    )
    widthExpansionConstraint.priority = BezierModalPresentationConstant.widthExpansionPriority

    let maxHeightConstraint = self.modalView.heightAnchor.constraint(
      lessThanOrEqualTo: self.view.safeAreaLayoutGuide.heightAnchor
    )

    NSLayoutConstraint.activate([
      self.dimView.topAnchor.constraint(equalTo: self.view.topAnchor),
      self.dimView.bottomAnchor.constraint(equalTo: self.view.bottomAnchor),
      self.dimView.leadingAnchor.constraint(equalTo: self.view.leadingAnchor),
      self.dimView.trailingAnchor.constraint(equalTo: self.view.trailingAnchor),
      self.modalView.centerXAnchor.constraint(equalTo: self.view.centerXAnchor),
      centerYConstraint,
      widthExpansionConstraint,
      maxHeightConstraint,
      self.modalView.leadingAnchor.constraint(
        greaterThanOrEqualTo: self.view.leadingAnchor,
        constant: BezierModalPresentationConstant.horizontalMargin
      ),
      self.modalView.trailingAnchor.constraint(
        lessThanOrEqualTo: self.view.trailingAnchor,
        constant: -BezierModalPresentationConstant.horizontalMargin
      ),
    ])

    let tapGesture = UITapGestureRecognizer(target: self, action: #selector(self.handleDimTap))
    tapGesture.cancelsTouchesInView = false
    tapGesture.delegate = self
    self.dimView.addGestureRecognizer(tapGesture)

    self.refreshAppearance()
  }

  // MARK: - Refresh

  private func refreshAppearance() {
    self.dimView.backgroundColor = BezierModalPresentationConstant.dimToken.palette(self)
  }
}

// MARK: - Keyboard

extension BezierModalViewController {
  private func observeKeyboard() {
    let center = NotificationCenter.default
    center.addObserver(
      self, selector: #selector(self.keyboardWillChangeFrame(_:)),
      name: UIResponder.keyboardWillChangeFrameNotification, object: nil
    )
    center.addObserver(
      self, selector: #selector(self.focusDidChange),
      name: UITextField.textDidBeginEditingNotification, object: nil
    )
    center.addObserver(
      self, selector: #selector(self.focusDidChange),
      name: UITextView.textDidBeginEditingNotification, object: nil
    )
    center.addObserver(
      self, selector: #selector(self.focusDidChange),
      name: UITextView.textDidChangeNotification, object: nil
    )
  }

  @objc private func handleDimTap() {
    self.view.window?.endEditing(true)
  }

  @objc private func keyboardWillChangeFrame(_ notification: Notification) {
    guard let endFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
    let duration = notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? TimeInterval ?? 0.25
    let curve = notification.userInfo?[UIResponder.keyboardAnimationCurveUserInfoKey] as? UInt ?? 7

    self.keyboardHeight = self.dockedKeyboardHeight(for: endFrame)
    self.relayoutAnimated(duration: duration, options: UIView.AnimationOptions(rawValue: curve << 16))
  }

  @objc private func focusDidChange() {
    guard self.isViewLoaded, self.view.window != nil else { return }
    self.relayoutAnimated(duration: 0.25, options: .curveEaseInOut)
  }

  private func relayoutAnimated(duration: TimeInterval, options: UIView.AnimationOptions) {
    guard self.isViewLoaded else { return }
    self.view.layoutIfNeeded()
    let offset = self.makeCenterYOffset()
    guard self.view.window != nil else {
      self.applyCenterYOffset(offset)
      return
    }
    UIView.animate(withDuration: duration, delay: 0, options: options) {
      self.applyCenterYOffset(offset)
      self.view.layoutIfNeeded()
    }
  }

  private func dockedKeyboardHeight(for screenFrame: CGRect) -> CGFloat {
    guard let screenSpace = self.view.window?.screen.coordinateSpace else { return 0 }
    let frame = self.view.convert(screenFrame, from: screenSpace)
    guard frame.maxY >= self.view.bounds.maxY - 1 else { return 0 }
    let intersection = self.view.bounds.intersection(frame)
    return intersection.isNull ? 0 : intersection.height
  }

  private func syncKeyboardHeightFromLayoutGuide() {
    self.view.layoutIfNeeded()
    let guideFrame = self.view.keyboardLayoutGuide.layoutFrame
    let overlap = self.view.bounds.maxY - guideFrame.minY
    let height = overlap > self.view.safeAreaInsets.bottom + 1 ? overlap : 0
    guard height != self.keyboardHeight else { return }
    self.keyboardHeight = height
    self.relayoutAnimated(duration: 0.25, options: .curveEaseInOut)
  }

  private func applyCenterYOffset(_ offset: CGFloat) {
    guard let constraint = self.centerYConstraint, abs(constraint.constant - offset) > 0.01 else { return }
    constraint.constant = offset
  }

  private var availableBottom: CGFloat {
    let bottomInset = self.keyboardHeight > 0 ? self.keyboardHeight : self.view.safeAreaInsets.bottom
    return self.view.bounds.height - bottomInset
  }

  private func makeCenterYOffset() -> CGFloat {
    let bounds = self.view.bounds
    let safeTop = self.view.safeAreaInsets.top
    let availableBottom = self.availableBottom
    let preferredCenterY = self.keyboardHeight > 0 ? (safeTop + availableBottom) / 2 : bounds.midY

    let modalHeight = self.modalView.bounds.height
    let actionRect = (self.modalView as? BezierModalActionAreaProviding)?.actionAreaRect
    let originY = BezierModalVerticalLayout.originY(
      modalHeight: modalHeight,
      preferredCenterY: preferredCenterY,
      availableTop: safeTop,
      availableBottom: availableBottom,
      focusRect: self.focusRect(actionRect: actionRect),
      actionRect: actionRect
    )
    return originY + modalHeight / 2 - bounds.midY
  }

  private func focusRect(actionRect: CGRect?) -> CGRect? {
    guard let responder = self.modalView.firstResponderDescendant() else { return nil }
    let fieldRect = responder.convert(responder.bounds, to: self.modalView)

    let availableHeight = self.availableBottom - self.view.safeAreaInsets.top
    var requiredHeight = fieldRect.height + BezierModalVerticalLayout.focusPadding * 2
    if let actionRect {
      requiredHeight = max(fieldRect.maxY, actionRect.maxY) - min(fieldRect.minY, actionRect.minY)
    }
    guard requiredHeight > availableHeight,
          let textInput = responder as? UITextInput,
          let range = textInput.selectedTextRange
    else { return fieldRect }
    return responder.convert(textInput.caretRect(for: range.end), to: self.modalView)
  }
}

// 카드 높이만 바뀌면 컨트롤러의 view는 다시 배치되지 않아 viewDidLayoutSubviews가 불리지 않는다
private final class BezierModalDimView: UIView {
  var onLayout: (() -> Void)?

  override func layoutSubviews() {
    super.layoutSubviews()
    self.onLayout?()
  }
}

extension BezierModalViewController: UIGestureRecognizerDelegate {
  public func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
    guard let touchedView = touch.view else { return true }
    return !touchedView.isDescendant(of: self.modalView)
  }
}

extension UIView {
  fileprivate func firstResponderDescendant() -> UIView? {
    if self.isFirstResponder { return self }
    for subview in self.subviews {
      if let found = subview.firstResponderDescendant() { return found }
    }
    return nil
  }
}
