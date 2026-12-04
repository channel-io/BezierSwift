//
//  BezierSectionItem.swift
//  BezierSwift
//

import UIKit
import UIKit.UIGestureRecognizerSubclass

/// `BezierSection` 안에 넣는 리스트 행 아이템 (UIKit). leading(아이콘/아바타/커스텀) · 텍스트 · description · centerSlot · 우측 accessory로 구성되며 탭·pressed·disabled 상호작용을 지원한다. 섹션 밖 독립 리스트 행에는 `BezierBaseItem`을 쓴다. SwiftUI에서는 `SUBezierSectionItem`을 사용한다.
public final class BezierSectionItem: UIControl, BezierComponentable {
  // MARK: - BezierComponentable

  public var colorTheme: BezierColorTheme { .systemBezierColorTheme() }
  public var componentTheme: BezierComponentTheme = .normal {
    didSet {
      self.accessoryView.componentTheme = self.componentTheme
      self.refreshAppearance()
    }
  }

  // MARK: - Public Properties

  /// 행 크기(small/medium/large) (기본값 `.medium`).
  public var size: BezierSectionItemSize = .medium {
    didSet { if oldValue != self.size { self.refreshSize() } }
  }

  /// 행 본문(label) 텍스트 (기본값 `""`).
  public var content: String = "" {
    didSet { if oldValue != self.content { self.refreshText() } }
  }

  /// 본문 아래 보조 설명. `nil`/빈 문자열이면 숨긴다. `large`는 nested, 그 외는 행 아래 de-nest로 배치한다.
  public var itemDescription: String? {
    didSet { if oldValue != self.itemDescription { self.refreshDescription() } }
  }

  /// leading 콘텐츠 유형(none/icon/avatar/custom) (기본값 `.none`).
  public var leading: BezierSectionItemLeading<UIView> = .none {
    didSet {
      self.refreshLeading()
      self.refreshAppearance()
    }
  }

  /// label 우측에 인라인으로 붙는 슬롯 뷰(높이 24). custom leading에서는 지원하지 않는다.
  public var centerSlot: UIView? {
    didSet {
      self.updateSlot(container: self.centerSlotContainer, old: oldValue, new: self.centerSlot)
      self.refreshText()
    }
  }

  /// custom leading일 때 label 대신 중앙을 채우는 자유 콘텐츠 뷰.
  public var customCenterContent: UIView? {
    didSet {
      self.updateSlot(container: self.customCenterContainer, old: oldValue, new: self.customCenterContent)
      self.refreshText()
    }
  }

  /// 우측 accessory(navigation/toggle 등). `nil`이면 숨긴다.
  public var accessory: BezierSectionItemAccessory<UIView>? {
    didSet { self.accessoryView.apply(self.accessory) }
  }

  /// 삭제 등 파괴적 액션 표시. `true`면 leading 아이콘·본문을 red 색으로 그린다 (기본값 `false`).
  public var isDestructive: Bool = false {
    didSet { if oldValue != self.isDestructive { self.refreshAppearance() } }
  }

  /// 행 탭 핸들러. `nil`이면 비인터랙티브(pressed 없음)가 된다.
  public var onTap: (() -> Void)? {
    didSet { self.refreshInteraction() }
  }

  /// 눌림 스타일 (기본값 `.inSection`). 섹션 카드 없이 리스트 행으로 단독 배치할 때 `.standalone`을 지정한다.
  public var pressStyle: BezierSectionItemPressStyle = .inSection {
    didSet { if oldValue != self.pressStyle { self.refreshPressStyle() } }
  }

  // MARK: - State

  public override var isHighlighted: Bool {
    didSet {
      if oldValue != self.isHighlighted {
        self.refreshAppearance()
        self.refreshPressScale()
      }
    }
  }

  public override var isEnabled: Bool {
    didSet { if oldValue != self.isEnabled { self.refreshEnabled() } }
  }

  // MARK: - Subviews

  private let rootStackView: UIStackView = {
    let stackView = UIStackView()
    stackView.axis = .horizontal
    stackView.alignment = .center
    stackView.distribution = .fill
    stackView.spacing = BezierSectionItemConstant.slotSpacing
    stackView.translatesAutoresizingMaskIntoConstraints = false
    stackView.isUserInteractionEnabled = false
    return stackView
  }()

  private let contentColumnStackView: UIStackView = {
    let stackView = UIStackView()
    stackView.axis = .vertical
    stackView.alignment = .fill
    stackView.distribution = .fill
    stackView.spacing = 0
    return stackView
  }()

  private let labelWrapperStackView: UIStackView = {
    let stackView = UIStackView()
    stackView.axis = .horizontal
    stackView.alignment = .center
    stackView.distribution = .fill
    stackView.spacing = BezierSectionItemConstant.slotSpacing
    return stackView
  }()

  private let leadingContainer = UIView()
  private let leadingIconImageView: UIImageView = {
    let imageView = UIImageView()
    imageView.contentMode = .scaleAspectFit
    return imageView
  }()

  private let centerContentStackView: UIStackView = {
    let stackView = UIStackView()
    stackView.axis = .vertical
    stackView.alignment = .fill
    stackView.distribution = .fill
    stackView.spacing = 0
    return stackView
  }()

  private let labelRowStackView: UIStackView = {
    let stackView = UIStackView()
    stackView.axis = .horizontal
    stackView.alignment = .center
    stackView.distribution = .fill
    stackView.spacing = BezierSectionItemConstant.labelRowSpacing
    return stackView
  }()

  private let contentLabel: UILabel = {
    let label = UILabel()
    label.numberOfLines = 1
    return label
  }()

  private let customCenterContainer = UIView()
  private let centerSlotContainer = UIView()
  private let labelSpacer = UIView()

  private let descriptionLabel: UILabel = {
    let label = UILabel()
    label.numberOfLines = 0
    return label
  }()

  private let denestDescriptionWrapper: UIView = {
    let view = UIView()
    view.insetsLayoutMarginsFromSafeArea = false
    return view
  }()

  private let accessoryView = BezierSectionItemAccessoryView()

  private let standaloneHighlightView: UIView = {
    let view = UIView()
    view.translatesAutoresizingMaskIntoConstraints = false
    view.isUserInteractionEnabled = false
    view.layer.cornerRadius = BezierSectionItemConstant.standaloneHighlightCornerRadius
    view.isHidden = true
    return view
  }()

  private let standaloneTouchSurfaceView: BezierSectionItemTouchSurfaceView = {
    let view = BezierSectionItemTouchSurfaceView()
    view.translatesAutoresizingMaskIntoConstraints = false
    view.isHidden = true
    return view
  }()

  private let standalonePressGestureRecognizer = BezierSectionItemPressGestureRecognizer()
  private let standaloneTapGestureRecognizer = UITapGestureRecognizer()
  private let standaloneGestureDelegate = BezierSectionItemStandaloneGestureDelegate()
  private var standalonePressAnimator: UIViewPropertyAnimator?
  private var isStandalonePressed = false

  // MARK: - Constraints

  private var leadingWidthConstraint: NSLayoutConstraint?
  private var leadingHeightConstraint: NSLayoutConstraint?
  private var minHeightConstraint: NSLayoutConstraint?

  // MARK: - Init

  /// size·본문 텍스트·description·눌림 스타일·탭 핸들러로 행을 만든다. leading·accessory 등 나머지 구성은 생성 후 프로퍼티로 지정한다.
  public init(
    size: BezierSectionItemSize = .medium,
    content: String,
    description: String? = nil,
    pressStyle: BezierSectionItemPressStyle = .inSection,
    onTap: (() -> Void)? = nil
  ) {
    self.size = size
    self.content = content
    self.itemDescription = description
    self.pressStyle = pressStyle
    self.onTap = onTap
    super.init(frame: .zero)
    self.setUp()
  }

  public required init?(coder: NSCoder) {
    super.init(coder: coder)
    self.setUp()
  }

  // MARK: - Setup

  private func setUp() {
    self.translatesAutoresizingMaskIntoConstraints = false

    self.setUpLeading()
    self.setUpCenter()
    self.setUpDescription()

    self.labelWrapperStackView.addArrangedSubview(self.leadingContainer)
    self.labelWrapperStackView.addArrangedSubview(self.centerContentStackView)
    self.contentColumnStackView.addArrangedSubview(self.labelWrapperStackView)
    self.contentColumnStackView.addArrangedSubview(self.denestDescriptionWrapper)
    self.rootStackView.addArrangedSubview(self.contentColumnStackView)
    self.rootStackView.addArrangedSubview(self.accessoryView)
    self.addSubview(self.standaloneHighlightView)
    self.addSubview(self.standaloneTouchSurfaceView)
    self.addSubview(self.rootStackView)

    let expandingPriority = UILayoutPriority(1)
    self.contentColumnStackView.setContentHuggingPriority(expandingPriority, for: .horizontal)
    self.contentColumnStackView.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    self.accessoryView.setContentHuggingPriority(.required, for: .horizontal)
    self.accessoryView.setContentCompressionResistancePriority(.required, for: .horizontal)

    let margins = self.layoutMarginsGuide
    let minHeightConstraint = self.heightAnchor.constraint(
      greaterThanOrEqualToConstant: self.size.minHeight
    )
    self.minHeightConstraint = minHeightConstraint
    NSLayoutConstraint.activate([
      self.rootStackView.topAnchor.constraint(equalTo: margins.topAnchor),
      self.rootStackView.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
      self.rootStackView.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
      self.rootStackView.bottomAnchor.constraint(equalTo: margins.bottomAnchor),
      minHeightConstraint,
    ])
    [self.standaloneHighlightView, self.standaloneTouchSurfaceView].forEach { view in
      NSLayoutConstraint.activate([
        view.topAnchor.constraint(equalTo: self.topAnchor),
        view.leadingAnchor.constraint(equalTo: self.leadingAnchor),
        view.trailingAnchor.constraint(equalTo: self.trailingAnchor),
        view.bottomAnchor.constraint(equalTo: self.bottomAnchor),
      ])
    }

    self.addTarget(self, action: #selector(self.handleTap), for: .touchUpInside)
    self.setUpStandaloneGestures()

    self.accessoryView.apply(self.accessory)
    self.refreshSize()
    self.refreshLeading()
    self.refreshInteraction()
    self.refreshEnabled()
    self.refreshPressStyle()
    BezierFontFamily.standard.observe(self) { $0.refreshText() }
  }

  private func setUpStandaloneGestures() {
    self.standalonePressGestureRecognizer.addTarget(self, action: #selector(self.handleStandalonePress(_:)))
    self.standaloneTapGestureRecognizer.addTarget(self, action: #selector(self.handleStandaloneTap))
    self.standaloneGestureDelegate.boundary = self
    [self.standalonePressGestureRecognizer, self.standaloneTapGestureRecognizer].forEach { recognizer in
      recognizer.delegate = self.standaloneGestureDelegate
      self.standaloneTouchSurfaceView.addGestureRecognizer(recognizer)
    }
  }

  private func setUpLeading() {
    self.leadingContainer.setContentHuggingPriority(.required, for: .horizontal)
    self.leadingContainer.setContentCompressionResistancePriority(.required, for: .horizontal)
    let widthConstraint = self.leadingContainer.widthAnchor.constraint(
      equalToConstant: self.size.leadingLength
    )
    let heightConstraint = self.leadingContainer.heightAnchor.constraint(
      equalToConstant: self.size.leadingLength
    )
    self.leadingWidthConstraint = widthConstraint
    self.leadingHeightConstraint = heightConstraint
    NSLayoutConstraint.activate([widthConstraint, heightConstraint])
  }

  private func setUpCenter() {
    let expandingPriority = UILayoutPriority(1)
    self.centerContentStackView.setContentHuggingPriority(expandingPriority, for: .horizontal)
    self.centerContentStackView.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

    self.contentLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    self.customCenterContainer.setContentHuggingPriority(expandingPriority, for: .horizontal)
    self.customCenterContainer.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    self.centerSlotContainer.setContentHuggingPriority(.required, for: .horizontal)
    self.centerSlotContainer.setContentCompressionResistancePriority(.required, for: .horizontal)
    self.labelSpacer.setContentHuggingPriority(expandingPriority, for: .horizontal)
    self.labelSpacer.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

    self.centerSlotContainer.heightAnchor.constraint(
      equalToConstant: BezierSectionItemConstant.centerSlotHeight
    ).isActive = true

    self.labelRowStackView.addArrangedSubview(self.contentLabel)
    self.labelRowStackView.addArrangedSubview(self.customCenterContainer)
    self.labelRowStackView.addArrangedSubview(self.centerSlotContainer)
    self.labelRowStackView.addArrangedSubview(self.labelSpacer)
    self.centerContentStackView.addArrangedSubview(self.labelRowStackView)

    self.customCenterContainer.isHidden = true
    self.centerSlotContainer.isHidden = true
  }

  private func setUpDescription() {
    self.denestDescriptionWrapper.addSubview(self.descriptionLabel)
    self.descriptionLabel.translatesAutoresizingMaskIntoConstraints = false
    let margins = self.denestDescriptionWrapper.layoutMarginsGuide
    NSLayoutConstraint.activate([
      self.descriptionLabel.topAnchor.constraint(equalTo: margins.topAnchor),
      self.descriptionLabel.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
      self.descriptionLabel.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
      self.descriptionLabel.bottomAnchor.constraint(equalTo: margins.bottomAnchor),
    ])
    self.denestDescriptionWrapper.isHidden = true
  }

  // MARK: - Slot

  private func updateSlot(container: UIView, old: UIView?, new: UIView?) {
    old?.removeFromSuperview()
    guard let new else {
      container.isHidden = true
      return
    }
    new.translatesAutoresizingMaskIntoConstraints = false
    container.addSubview(new)
    NSLayoutConstraint.activate([
      new.topAnchor.constraint(equalTo: container.topAnchor),
      new.leadingAnchor.constraint(equalTo: container.leadingAnchor),
      new.trailingAnchor.constraint(equalTo: container.trailingAnchor),
      new.bottomAnchor.constraint(equalTo: container.bottomAnchor),
    ])
    container.isHidden = false
  }

  // MARK: - Trait

  public override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
    super.traitCollectionDidChange(previousTraitCollection)
    self.refreshAppearance()
  }

  public override func didMoveToWindow() {
    super.didMoveToWindow()
    if self.window == nil, self.pressStyle == .standalone {
      self.resetStandalonePress()
    }
  }

  // MARK: - Refresh

  private func refreshSize() {
    self.minHeightConstraint?.constant = self.size.minHeight
    self.directionalLayoutMargins = NSDirectionalEdgeInsets(
      top: self.size.verticalPadding,
      leading: BezierSectionItemConstant.horizontalPadding,
      bottom: self.size.verticalPadding,
      trailing: BezierSectionItemConstant.horizontalPadding
    )
    self.refreshLeading()
    self.setNeedsLayout()
  }

  private func refreshLeading() {
    self.leadingContainer.subviews
      .filter { $0 !== self.leadingIconImageView }
      .forEach { $0.removeFromSuperview() }
    self.leadingIconImageView.removeFromSuperview()

    switch self.leading {
    case .none:
      self.leadingContainer.isHidden = true

    case .icon(let icon):
      self.leadingContainer.isHidden = false
      self.leadingIconImageView.image = icon.uiImage?.withRenderingMode(.alwaysTemplate)
      self.leadingIconImageView.translatesAutoresizingMaskIntoConstraints = false
      self.leadingContainer.addSubview(self.leadingIconImageView)
      NSLayoutConstraint.activate([
        self.leadingIconImageView.topAnchor.constraint(equalTo: self.leadingContainer.topAnchor),
        self.leadingIconImageView.leadingAnchor.constraint(equalTo: self.leadingContainer.leadingAnchor),
        self.leadingIconImageView.trailingAnchor.constraint(equalTo: self.leadingContainer.trailingAnchor),
        self.leadingIconImageView.bottomAnchor.constraint(equalTo: self.leadingContainer.bottomAnchor),
      ])

    case .avatar(let view), .custom(let view):
      self.leadingContainer.isHidden = false
      view.translatesAutoresizingMaskIntoConstraints = false
      self.leadingContainer.addSubview(view)
      NSLayoutConstraint.activate([
        view.topAnchor.constraint(equalTo: self.leadingContainer.topAnchor),
        view.leadingAnchor.constraint(equalTo: self.leadingContainer.leadingAnchor),
        view.trailingAnchor.constraint(equalTo: self.leadingContainer.trailingAnchor),
        view.bottomAnchor.constraint(equalTo: self.leadingContainer.bottomAnchor),
      ])
    }

    let length = self.leading.leadingLength(size: self.size)
    self.leadingWidthConstraint?.constant = length
    self.leadingHeightConstraint?.constant = length

    self.refreshText()
    self.refreshDescription()
  }

  private func refreshDescription() {
    let isCustom = self.leading.isCustom
    let description = (self.itemDescription?.isEmpty == false && !isCustom) ? self.itemDescription : nil

    if self.size.isDescriptionNested {
      if self.descriptionLabel.superview !== self.centerContentStackView {
        self.descriptionLabel.removeFromSuperview()
        self.centerContentStackView.addArrangedSubview(self.descriptionLabel)
      }
      self.denestDescriptionWrapper.isHidden = true
      self.centerContentStackView.spacing = BezierSectionItemConstant.nestedDescriptionSpacing
      self.descriptionLabel.isHidden = description == nil
    } else {
      if self.descriptionLabel.superview !== self.denestDescriptionWrapper {
        self.descriptionLabel.removeFromSuperview()
        self.setUpDescription()
      }
      self.descriptionLabel.isHidden = false
      self.centerContentStackView.spacing = 0
      self.denestDescriptionWrapper.isHidden = description == nil
      self.denestDescriptionWrapper.directionalLayoutMargins = NSDirectionalEdgeInsets(
        top: 0,
        leading: self.leading.hasLeadingContent ? BezierSectionItemConstant.descriptionIndent : 0,
        bottom: 0,
        trailing: 0
      )
    }

    self.refreshText()
  }

  private func refreshInteraction() {
    self.isUserInteractionEnabled = self.onTap != nil
    if self.onTap == nil {
      BezierPressFeedback.reset(self.rootStackView)
      if self.pressStyle == .standalone {
        self.resetStandalonePress()
      }
    }
  }

  private func refreshPressStyle() {
    let isStandalone = self.pressStyle == .standalone
    BezierPressFeedback.reset(self.rootStackView)
    self.resetStandalonePress()
    self.standaloneHighlightView.isHidden = !isStandalone
    self.standaloneTouchSurfaceView.isHidden = !isStandalone
    self.standalonePressGestureRecognizer.isEnabled = isStandalone
    self.standaloneTapGestureRecognizer.isEnabled = isStandalone
    self.refreshAppearance()
  }

  private func refreshPressScale() {
    guard self.pressStyle == .inSection else { return }
    guard self.onTap != nil else {
      BezierPressFeedback.reset(self.rootStackView)
      return
    }
    BezierPressFeedback.apply(isPressed: self.isHighlighted, to: self.rootStackView)
  }

  private func refreshEnabled() {
    self.alpha = self.isEnabled ? 1 : BezierSectionItemConstant.disabledOpacity
    if !self.isEnabled, self.pressStyle == .standalone {
      self.resetStandalonePress()
    }
  }

  private func refreshAppearance() {
    self.backgroundColor = (self.pressStyle == .inSection && self.isHighlighted)
      ? BezierSectionItemConstant.pressedBackgroundColor.palette(self)
      : .clear
    self.standaloneHighlightView.backgroundColor = self.standaloneHighlightColor(isPressed: self.isStandalonePressed)

    if case .icon = self.leading {
      let iconColor = self.isDestructive
        ? BezierSectionItemConstant.destructiveIconColor
        : BezierSectionItemConstant.leadingIconColor
      self.leadingIconImageView.tintColor = iconColor.palette(self)
    }

    self.refreshText()
  }

  private func refreshText() {
    let isCustom = self.leading.isCustom
    let showsContentLabel = !self.content.isEmpty && (!isCustom || self.customCenterContent == nil)

    if showsContentLabel {
      let contentColor = self.isDestructive
        ? BezierSectionItemConstant.destructiveContentColor
        : BezierSectionItemConstant.contentColor
      let typography = BezierSectionItemConstant.contentTypography
      let font = typography.uiFont
      self.contentLabel.attributedText = self.content.applyBezierFont(
        height: typography.lineHeight,
        font: font,
        color: contentColor.palette(self),
        letterSpacing: typography.letterSpacing,
        alignment: .left,
        lineBreakMode: .byTruncatingTail,
        baselineOffset: (typography.lineHeight - font.lineHeight) / 2
      )
      self.contentLabel.isHidden = false
    } else {
      self.contentLabel.attributedText = nil
      self.contentLabel.isHidden = true
    }

    self.customCenterContainer.isHidden = !(isCustom && self.customCenterContent != nil)
    if isCustom {
      self.centerSlotContainer.isHidden = true
    } else {
      self.centerSlotContainer.isHidden = self.centerSlot == nil
    }

    if let description = self.itemDescription, !description.isEmpty, !isCustom {
      self.descriptionLabel.attributedText = BezierSectionItemConstant.descriptionTypography.attributedString(
        self,
        text: description,
        semanticColorToken: BezierSectionItemConstant.descriptionColor,
        alignment: .left,
        lineBreakMode: .byWordWrapping
      )
    } else {
      self.descriptionLabel.attributedText = nil
    }
  }

  // MARK: - Action

  @objc private func handleTap() {
    self.onTap?()
  }

  @objc private func handleStandaloneTap() {
    guard self.canStandalonePress else { return }
    self.onTap?()
  }

  @objc private func handleStandalonePress(_ recognizer: UIGestureRecognizer) {
    switch recognizer.state {
    case .began:
      guard self.canStandalonePress else { return }
      self.standalonePressIn()
    case .ended, .cancelled, .failed:
      guard self.isStandalonePressed else { return }
      self.standalonePressRelease()
    default:
      break
    }
  }

  // MARK: - Standalone Press

  private var canStandalonePress: Bool {
    self.pressStyle == .standalone && self.onTap != nil && self.isEnabled
  }

  private var isStandaloneScaleEnabled: Bool {
    !UIAccessibility.isReduceMotionEnabled
  }

  private func standaloneHighlightColor(isPressed: Bool) -> UIColor {
    let token = isPressed
      ? BezierSectionItemConstant.standalonePressedBackgroundColor
      : BezierSectionItemConstant.standaloneRestBackgroundColor
    return token.palette(self)
  }

  private func standalonePressIn() {
    self.isStandalonePressed = true
    self.standalonePressAnimator?.stopAnimation(true)
    self.layer.removeAnimation(forKey: Self.standaloneReleaseAnimationKey)
    self.transform = .identity

    let pressedColor = self.standaloneHighlightColor(isPressed: true)
    let animator = UIViewPropertyAnimator(
      duration: BezierPressFeedback.pressInDuration,
      controlPoint1: BezierSectionItemConstant.standalonePressInControlPoint1,
      controlPoint2: BezierSectionItemConstant.standalonePressInControlPoint2
    ) { [weak self] in
      guard let self else { return }
      self.standaloneHighlightView.backgroundColor = pressedColor
      if self.isStandaloneScaleEnabled {
        self.transform = CGAffineTransform(
          scaleX: BezierPressFeedback.pressScale,
          y: BezierPressFeedback.pressScale
        )
      }
    }
    self.standalonePressAnimator = animator
    animator.startAnimation()
  }

  private func standalonePressRelease() {
    self.isStandalonePressed = false
    self.standalonePressAnimator?.stopAnimation(true)
    self.standalonePressAnimator = nil

    let restColor = self.standaloneHighlightColor(isPressed: false)
    UIViewPropertyAnimator(
      duration: BezierSectionItemConstant.standaloneHighlightFadeDuration,
      curve: .easeInOut
    ) { [weak self] in
      self?.standaloneHighlightView.backgroundColor = restColor
    }
    .startAnimation()

    self.transform = .identity
    guard self.isStandaloneScaleEnabled else { return }

    let keyframe = CAKeyframeAnimation(keyPath: "transform.scale")
    keyframe.values = BezierPressFeedback.releaseScaleValues
    keyframe.keyTimes = BezierPressFeedback.releaseScaleKeyTimes
    keyframe.duration = BezierPressFeedback.releaseDuration
    keyframe.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
    keyframe.isRemovedOnCompletion = true
    self.layer.add(keyframe, forKey: Self.standaloneReleaseAnimationKey)
  }

  private func resetStandalonePress() {
    self.isStandalonePressed = false
    self.standalonePressAnimator?.stopAnimation(true)
    self.standalonePressAnimator = nil
    self.layer.removeAnimation(forKey: Self.standaloneReleaseAnimationKey)
    self.transform = .identity
    self.standaloneHighlightView.layer.removeAllAnimations()
    self.standaloneHighlightView.backgroundColor = self.standaloneHighlightColor(isPressed: false)
  }

  private static let standaloneReleaseAnimationKey = "bezierSectionItemStandaloneRelease"
}

// MARK: - Standalone Touch

private final class BezierSectionItemStandaloneGestureDelegate: NSObject, UIGestureRecognizerDelegate {
  weak var boundary: UIView?

  func gestureRecognizer(
    _ gestureRecognizer: UIGestureRecognizer,
    shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
  ) -> Bool {
    true
  }

  func gestureRecognizer(
    _ gestureRecognizer: UIGestureRecognizer,
    shouldReceive touch: UITouch
  ) -> Bool {
    var view = touch.view
    while let current = view, current !== self.boundary {
      if current is UIControl { return false }
      view = current.superview
    }
    return true
  }
}

private final class BezierSectionItemTouchSurfaceView: UIView {
  override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {}
  override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {}
  override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {}
  override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {}
}

private final class BezierSectionItemPressGestureRecognizer: UIGestureRecognizer {
  override init(target: Any?, action: Selector?) {
    super.init(target: target, action: action)
    self.cancelsTouchesInView = false
    self.delaysTouchesBegan = false
    self.delaysTouchesEnded = false
  }

  override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
    super.touchesBegan(touches, with: event)
    guard self.state == .possible else {
      touches.forEach { self.ignore($0, for: event) }
      return
    }
    self.state = .began
  }

  override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
    super.touchesMoved(touches, with: event)
    if self.state == .began || self.state == .changed {
      self.state = .changed
    }
  }

  override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
    super.touchesEnded(touches, with: event)
    self.state = .ended
  }

  override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
    super.touchesCancelled(touches, with: event)
    self.state = .cancelled
  }
}
