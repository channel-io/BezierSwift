import SwiftUI
import Testing
import UIKit
@testable import BezierSwift

@Suite("BezierModal 높이 고정", .serialized)
@MainActor
struct BezierModalHeightLockTests {
  @Test("표시 후 콘텐츠가 커져도 카드 높이는 그대로다")
  func keepsHeightWhenContentGrows() {
    let (content, height) = makeContent(height: 200)
    let controller = BezierModalViewController(contentView: content)
    let window = present(controller)
    let presented = controller.modalView.bounds.height

    height.constant = 500
    layout(window)

    #expect(presented == 236)
    #expect(controller.modalView.bounds.height == presented)
  }

  @Test("표시 후 콘텐츠가 작아져도 카드 높이는 그대로다")
  func keepsHeightWhenContentShrinks() {
    let (content, height) = makeContent(height: 200)
    let controller = BezierModalViewController(contentView: content)
    let window = present(controller)

    height.constant = 50
    layout(window)

    #expect(controller.modalView.bounds.height == 236)
  }

  @Test("intrinsic 크기가 바뀌는 콘텐츠도 카드 높이를 바꾸지 않는다")
  func keepsHeightWhenIntrinsicSizeChanges() {
    let label = UILabel()
    label.numberOfLines = 0
    label.text = "한 줄"
    let controller = BezierModalViewController(contentView: label)
    let window = present(controller)
    let presented = controller.modalView.bounds.height

    label.text = Array(repeating: "여러 줄", count: 20).joined(separator: "\n")
    layout(window)

    #expect(controller.modalView.bounds.height == presented)
  }

  @Test("안전 영역보다 큰 콘텐츠는 안전 영역 높이로 제한한다")
  func capsOversizedContent() {
    let (content, _) = makeContent(height: 1000)
    let controller = BezierModalViewController(contentView: content)
    _ = present(controller)

    #expect(controller.modalView.bounds.height == controller.view.safeAreaLayoutGuide.layoutFrame.height)
  }

  @Test("ConfirmModal 커스텀 콘텐츠가 커져도 버튼은 카드 안에 남는다")
  func keepsButtonsWhenCustomContentGrows() {
    let (content, height) = makeContent(height: 100)
    let modal = BezierConfirmModal(
      title: "제목", customContent: content,
      confirmAction: .init(title: "확인"), cancelAction: .init(title: "취소")
    )
    let controller = BezierModalViewController(modalView: modal)
    let window = present(controller)
    let presented = modal.bounds.height

    height.constant = 500
    layout(window)

    #expect(modal.bounds.height == presented)
    #expect(isInside(modal.confirmButton, modal))
  }

  @Test("ConfirmModal 설명이 길어져도 버튼은 카드 안에 남는다")
  func keepsButtonsWhenDescriptionGrows() {
    let modal = BezierConfirmModal(
      title: "제목", description: "설명",
      confirmAction: .init(title: "확인"), cancelAction: nil
    )
    let controller = BezierModalViewController(modalView: modal)
    let window = present(controller)
    let presented = modal.bounds.height

    modal.descriptionText = Array(repeating: "긴 설명", count: 40).joined(separator: "<br>")
    layout(window)

    #expect(modal.bounds.height == presented)
    #expect(isInside(modal.confirmButton, modal))
  }

  @Test("화면이 작아지면 안전 영역에 맞추고 돌아오면 원래 높이를 쓰며 콘텐츠 변화는 반영하지 않는다")
  func keepsPresentedHeightAcrossViewSizeChanges() {
    let (content, height) = makeContent(height: 500)
    let controller = BezierModalViewController(contentView: content)
    let window = present(controller)

    height.constant = 700
    resize(window, controller, to: CGSize(width: 800, height: 400))
    #expect(controller.modalView.bounds.height == controller.view.safeAreaLayoutGuide.layoutFrame.height)

    resize(window, controller, to: CGSize(width: 400, height: 800))
    #expect(controller.modalView.bounds.height == 536)
  }

  @Test("지정한 높이로 커지거나 작아지고 가운데를 유지한다", arguments: [CGFloat(400), 150])
  func setsHeight(height: CGFloat) {
    let (content, _) = makeContent(height: 200)
    let controller = BezierModalViewController(contentView: content)
    let window = present(controller)

    controller.setModalHeight(height, animated: false)
    layout(window)

    #expect(controller.modalView.bounds.height == height)
    #expect(abs(controller.modalView.frame.midY - controller.view.bounds.midY) < 1)
  }

  @Test("같은 값을 여러 번 지정해도 누적되지 않는다")
  func settingSameHeightIsIdempotent() {
    let (content, _) = makeContent(height: 200)
    let controller = BezierModalViewController(contentView: content)
    let window = present(controller)

    controller.setModalHeight(300, animated: false)
    controller.setModalHeight(300, animated: false)
    layout(window)

    #expect(controller.modalView.bounds.height == 300)
  }

  @Test("표시 전에 지정한 높이는 표시 후에 반영한다")
  func appliesHeightRequestedBeforeAppearance() {
    let (content, _) = makeContent(height: 200)
    let controller = BezierModalViewController(contentView: content)

    controller.setModalHeight(400, animated: false)
    let window = present(controller)
    layout(window)

    #expect(controller.modalView.bounds.height == 400)
  }

  @Test("안전 영역을 넘지 않고, 0 이하이거나 유한하지 않은 값은 무시한다")
  func limitsHeight() {
    let (content, _) = makeContent(height: 200)
    let controller = BezierModalViewController(contentView: content)
    let window = present(controller)

    for invalid: CGFloat in [0, -100, .nan, .infinity] {
      controller.setModalHeight(invalid, animated: false)
      layout(window)
      #expect(controller.modalView.bounds.height == 236)
    }

    controller.setModalHeight(2000, animated: false)
    layout(window)
    #expect(controller.modalView.bounds.height == controller.view.safeAreaLayoutGuide.layoutFrame.height)
  }

  @Test("지정한 높이는 화면 크기가 바뀌었다 돌아와도 유지한다")
  func keepsRequestedHeightAcrossViewSizeChanges() {
    let (content, _) = makeContent(height: 500)
    let controller = BezierModalViewController(contentView: content)
    let window = present(controller)

    controller.setModalHeight(636, animated: false)
    resize(window, controller, to: CGSize(width: 800, height: 400))
    resize(window, controller, to: CGSize(width: 400, height: 800))

    #expect(controller.modalView.bounds.height == 636)
  }

  @Test("ConfirmModal은 늘어난 만큼 커스텀 콘텐츠 영역이 커진다")
  func setsConfirmModalHeight() {
    let content = UILabel()
    content.text = "내용"
    let modal = BezierConfirmModal(
      title: "제목", customContent: content,
      confirmAction: .init(title: "확인"), cancelAction: nil
    )
    let controller = BezierModalViewController(modalView: modal)
    let window = present(controller)
    let modalHeight = modal.bounds.height
    let contentHeight = content.bounds.height

    controller.setModalHeight(modalHeight + 80, animated: false)
    layout(window)

    #expect(modal.bounds.height == modalHeight + 80)
    #expect(content.bounds.height == contentHeight + 80)
    #expect(isInside(modal.confirmButton, modal))
  }

  @Test("커스텀 콘텐츠가 없는 ConfirmModal도 지정한 높이가 되고 버튼은 카드 안에 남는다")
  func setsConfirmModalHeightWithoutCustomContent() {
    let modal = BezierConfirmModal(
      title: "제목", description: "설명",
      confirmAction: .init(title: "확인"), cancelAction: nil
    )
    let controller = BezierModalViewController(modalView: modal)
    let window = present(controller)
    let height = modal.bounds.height + 80

    controller.setModalHeight(height, animated: false)
    layout(window)

    #expect(modal.bounds.height == height)
    #expect(isInside(modal.confirmButton, modal))
  }

  @Test("SwiftUI 콘텐츠는 환경 값으로 높이를 지정한다")
  func swiftUIContentSetsHeight() async throws {
    var requested: [CGFloat] = []
    let hosting = UIHostingController(rootView: BezierModalEnvironmentContent(
      content: SetHeightOnAppear(height: 320),
      environment: EnvironmentValues(),
      heightAction: BezierModalHeightAction { height, _ in requested.append(height) }
    ))
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 300))
    window.rootViewController = hosting
    window.isHidden = false
    layout(window)
    try await Task.sleep(nanoseconds: 200_000_000)

    #expect(requested == [320])
  }

  @Test("SwiftUI 콘텐츠가 고정 높이를 넘으면 상단부터 보이고 아래로 넘친다")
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

private struct MarkerView: UIViewRepresentable {
  let view: UIView

  func makeUIView(context: Context) -> UIView { self.view }
  func updateUIView(_ uiView: UIView, context: Context) {}
}

private struct SetHeightOnAppear: View {
  @Environment(\.setBezierModalHeight) private var setModalHeight
  let height: CGFloat

  var body: some View {
    Color.clear.onAppear { self.setModalHeight(self.height) }
  }
}
