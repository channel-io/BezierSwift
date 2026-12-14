import SwiftUI
import Testing
import UIKit
@testable import BezierSwift

@Suite("BezierModal 높이", .serialized)
@MainActor
struct BezierModalHeightTests {
  @Test("카드는 콘텐츠를 따라 늘고 줄며, 반복해도 누적되지 않는다")
  func followsContentHeight() {
    let (content, height) = makeContent(height: 200)
    let controller = BezierModalViewController(contentView: content)
    let window = present(controller)

    for contentHeight: CGFloat in [200, 500, 50, 500, 200] {
      height.constant = contentHeight
      layout(window)
      #expect(controller.modalView.bounds.height == contentHeight + 36)
      #expect(abs(controller.modalView.frame.midY - controller.view.bounds.midY) < 1)
    }
  }

  @Test("intrinsic 크기가 바뀌면 카드 높이도 바뀐다")
  func followsIntrinsicSize() {
    let label = UILabel()
    label.numberOfLines = 0
    label.text = "한 줄"
    let controller = BezierModalViewController(contentView: label)
    let window = present(controller)
    let presented = controller.modalView.bounds.height

    label.text = Array(repeating: "여러 줄", count: 20).joined(separator: "\n")
    layout(window)

    #expect(controller.modalView.bounds.height > presented)
    #expect(controller.modalView.bounds.height == label.bounds.height + 36)
  }

  @Test("콘텐츠 높이가 그대로면 카드를 다시 배치하지 않는다")
  func skipsLayoutForSameHeight() {
    let (content, height) = makeContent(height: 200)
    let modal = LayoutCountingView()
    content.translatesAutoresizingMaskIntoConstraints = false
    modal.addSubview(content)
    NSLayoutConstraint.activate([
      content.topAnchor.constraint(equalTo: modal.topAnchor),
      content.bottomAnchor.constraint(equalTo: modal.bottomAnchor),
      content.leadingAnchor.constraint(equalTo: modal.leadingAnchor),
      content.trailingAnchor.constraint(equalTo: modal.trailingAnchor),
    ])
    let controller = BezierModalViewController(modalView: modal)
    let window = present(controller)
    let count = modal.layoutCount

    height.constant = 200
    window.layoutIfNeeded()

    #expect(modal.layoutCount == count)
  }

  @Test("스크롤뷰의 contentSize는 카드 높이에 들어가지 않는다")
  func ignoresScrollViewContentSize() {
    let scrollView = UIScrollView()
    let (inner, height) = makeContent(height: 100)
    inner.translatesAutoresizingMaskIntoConstraints = false
    scrollView.addSubview(inner)
    NSLayoutConstraint.activate([
      scrollView.heightAnchor.constraint(equalToConstant: 200),
      inner.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
      inner.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
      inner.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
      inner.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
      inner.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor),
    ])
    let controller = BezierModalViewController(contentView: scrollView)
    let window = present(controller)

    height.constant = 2000
    layout(window)

    #expect(scrollView.contentSize.height == 2000)
    #expect(controller.modalView.bounds.height == 236)
  }

  @Test("안전 영역보다 큰 콘텐츠는 눌리지 않고 잘리며, 다시 작아지면 카드도 줄어든다")
  func capsOversizedContentAndShrinksBack() {
    let (content, height) = makeContent(height: 200)
    let controller = BezierModalViewController(contentView: content)
    let window = present(controller)

    height.constant = 2000
    layout(window)
    #expect(controller.modalView.bounds.height == controller.view.safeAreaLayoutGuide.layoutFrame.height)
    #expect(content.bounds.height == 2000)

    height.constant = 100
    layout(window)
    #expect(controller.modalView.bounds.height == 136)
    #expect(content.bounds.height == 100)
  }

  @Test("ConfirmModal 커스텀 콘텐츠가 화면보다 커도 제목과 설명은 눌리지 않는다")
  func keepsLabelsWhenCustomContentOutgrows() {
    let (content, height) = makeContent(height: 100)
    let modal = BezierConfirmModal(
      title: "제목", description: "설명", customContent: content,
      confirmAction: .init(title: "확인"), cancelAction: nil
    )
    let controller = BezierModalViewController(modalView: modal)
    let window = present(controller)
    let presented = labelHeights(in: modal)

    height.constant = 2000
    layout(window)

    #expect(labelHeights(in: modal) == presented)
    #expect(isInside(modal.confirmButton, modal))
  }

  @Test("키보드가 떠 있을 때 남은 영역보다 커지면 버튼을 키보드 위에 맞춘다")
  func keepsButtonsAboveKeyboardWhenContentOutgrows() {
    let (content, height) = makeContent(height: 50)
    let modal = BezierConfirmModal(
      title: "제목", customContent: content,
      confirmAction: .init(title: "확인"), cancelAction: nil
    )
    let controller = BezierModalViewController(modalView: modal)
    let window = present(controller)
    showKeyboard(height: 300, in: window)

    height.constant = 450
    window.layoutIfNeeded()
    window.layoutIfNeeded()

    #expect(modal.bounds.height > 500 - controller.view.safeAreaInsets.top)
    #expect(abs(modal.frame.maxY - 500) < 1)
  }

  @Test("ConfirmModal 커스텀 콘텐츠가 커지면 카드가 커지고 버튼은 카드 안에 남는다", arguments: [CGFloat(300), 2000])
  func growsConfirmModalWithCustomContent(height contentHeight: CGFloat) {
    let (content, height) = makeContent(height: 100)
    let modal = BezierConfirmModal(
      title: "제목", customContent: content,
      confirmAction: .init(title: "확인"), cancelAction: .init(title: "취소")
    )
    let controller = BezierModalViewController(modalView: modal)
    let window = present(controller)
    let presented = modal.bounds.height

    height.constant = contentHeight
    layout(window)

    let expected = min(presented + contentHeight - 100, controller.view.safeAreaLayoutGuide.layoutFrame.height)
    #expect(modal.bounds.height == expected)
    #expect(isInside(modal.confirmButton, modal))
  }

  @Test("ConfirmModal 설명이 화면보다 길어도 제목은 눌리지 않고 버튼은 카드 안에 남는다")
  func keepsButtonsWhenDescriptionGrows() {
    let modal = BezierConfirmModal(
      title: "제목", description: "설명",
      confirmAction: .init(title: "확인"), cancelAction: nil
    )
    let controller = BezierModalViewController(modalView: modal)
    let window = present(controller)
    let titleHeight = labelHeights(in: modal).first

    modal.descriptionText = Array(repeating: "긴 설명", count: 80).joined(separator: "<br>")
    layout(window)

    #expect(modal.bounds.height == controller.view.safeAreaLayoutGuide.layoutFrame.height)
    #expect(labelHeights(in: modal).first == titleHeight)
    #expect(isInside(modal.confirmButton, modal))
  }

  @Test("SwiftUI 콘텐츠가 카드 높이를 넘으면 상단부터 보이고 아래로 넘친다")
  func keepsSwiftUIContentTopAlignedWhenOverflowing() async throws {
    let marker = UIView()
    let hosting = UIHostingController(rootView: BezierModalEnvironmentContent(
      content: VStack(spacing: 0) {
        MarkerView(view: marker).frame(height: 50)
        Color.clear.frame(height: 500)
      },
      environment: EnvironmentValues()
    ))
    hosting.ignoreSafeAreaInsets()
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 200))
    window.rootViewController = hosting
    window.isHidden = false
    layout(window)
    try await Task.sleep(nanoseconds: 200_000_000)

    #expect(marker.window != nil)
    #expect(abs(marker.convert(marker.bounds, to: hosting.view).minY) < 1)
  }

  @Test("SwiftUI 콘텐츠가 바뀌면 카드 높이도 따라 바뀐다")
  func followsSwiftUIContentHeight() async throws {
    let hosting = UIHostingController(rootView: BezierModalEnvironmentContent(
      content: Color.clear.frame(height: 200), environment: EnvironmentValues()
    ))
    hosting.sizingOptions = .intrinsicContentSize
    hosting.ignoreSafeAreaInsets()
    let controller = BezierModalViewController(contentView: hosting.view)
    controller.addChild(hosting)
    hosting.didMove(toParent: controller)
    let window = present(controller)

    for contentHeight: CGFloat in [400, 100] {
      hosting.rootView = BezierModalEnvironmentContent(
        content: Color.clear.frame(height: contentHeight), environment: EnvironmentValues()
      )
      try await Task.sleep(nanoseconds: 200_000_000)
      layout(window)
      #expect(controller.modalView.bounds.height == contentHeight + 36)
    }
  }

  @Test("SwiftUI 콘텐츠의 높이에 키보드 여백이 더해지지 않는다")
  func excludesKeyboardInsetFromSwiftUIContentHeight() async throws {
    let hosting = UIHostingController(rootView: BezierModalEnvironmentContent(
      content: Color.clear.frame(height: 500), environment: EnvironmentValues()
    ))
    hosting.sizingOptions = .intrinsicContentSize
    hosting.ignoreSafeAreaInsets()
    let controller = BezierModalViewController(contentView: hosting.view)
    controller.addChild(hosting)
    hosting.didMove(toParent: controller)
    let window = present(controller)

    showKeyboard(height: 400, in: window)
    try await Task.sleep(nanoseconds: 200_000_000)
    window.layoutIfNeeded()

    #expect(controller.modalView.bounds.height == 536)
  }

  private func showKeyboard(height: CGFloat, in window: UIWindow) {
    let frame = CGRect(x: 0, y: window.bounds.height - height, width: window.bounds.width, height: height)
    NotificationCenter.default.post(
      name: UIResponder.keyboardWillChangeFrameNotification, object: nil,
      userInfo: [
        UIResponder.keyboardFrameEndUserInfoKey: window.convert(frame, to: window.screen.coordinateSpace),
        UIResponder.keyboardAnimationDurationUserInfoKey: 0.0,
      ]
    )
    window.layoutIfNeeded()
  }

  private func labelHeights(in view: UIView) -> [CGFloat] {
    view.subviews.flatMap { subview -> [CGFloat] in
      if subview is BezierButton { return [] }
      if let label = subview as? UILabel { return [label.bounds.height] }
      return labelHeights(in: subview)
    }
  }

  private func makeContent(height: CGFloat) -> (UIView, NSLayoutConstraint) {
    let content = UIView()
    let constraint = content.heightAnchor.constraint(equalToConstant: height)
    constraint.isActive = true
    return (content, constraint)
  }

  private func present(_ controller: BezierModalViewController) -> UIWindow {
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
    window.rootViewController = controller
    window.isHidden = false
    layout(window)
    controller.viewDidAppear(false)
    return window
  }

  private func layout(_ window: UIWindow) {
    window.setNeedsLayout()
    window.layoutIfNeeded()
  }

  private func resize(_ window: UIWindow, _ controller: UIViewController, to size: CGSize) {
    window.frame = CGRect(origin: .zero, size: size)
    controller.view.frame = window.bounds
    layout(window)
    layout(window)
  }

  private func isInside(_ view: UIView, _ container: UIView) -> Bool {
    view.bounds.height > 0 && container.bounds.contains(view.convert(view.bounds, to: container))
  }
}

private final class LayoutCountingView: UIView {
  var layoutCount = 0

  override func layoutSubviews() {
    super.layoutSubviews()
    self.layoutCount += 1
  }
}

private struct MarkerView: UIViewRepresentable {
  let view: UIView

  func makeUIView(context: Context) -> UIView { self.view }
  func updateUIView(_ uiView: UIView, context: Context) {}
}
