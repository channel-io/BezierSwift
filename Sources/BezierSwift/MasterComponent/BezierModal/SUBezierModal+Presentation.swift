//
//  SUBezierModal+Presentation.swift
//  BezierSwift
//

import SwiftUI
import UIKit

extension View {
  /// 이 뷰 위에 `SUBezierModal` 카드를 dim 배경과 함께 띄우는 modifier. `isPresented` 바인딩으로 표시·해제를 제어하고, `onDismiss`로 닫힘 시점을 후처리한다.
  public func bezierModal<ModalContent: View>(
    isPresented: Binding<Bool>,
    onDismiss: (() -> Void)? = nil,
    @ViewBuilder content: @escaping () -> ModalContent
  ) -> some View {
    self.background(
      SUBezierModalPresenter(
        isPresented: isPresented,
        onDismiss: onDismiss,
        modalContent: content
      )
    )
  }
}

struct SUBezierModalPresenter<ModalContent: View>: UIViewControllerRepresentable {
  @Binding var isPresented: Bool
  let onDismiss: (() -> Void)?
  let modalContent: () -> ModalContent

  final class Coordinator {
    var modalController: BezierModalViewController?
    var hostingController: UIHostingController<BezierModalEnvironmentContent<ModalContent>>?
    var environment = EnvironmentValues()
    var isDismissing = false
    var isActive = true
    var updatePresentation: (() -> Void)?
    var onDismiss: (() -> Void)?
  }

  func makeCoordinator() -> Coordinator {
    Coordinator()
  }

  func makeUIViewController(context: Context) -> BezierModalAnchorViewController {
    BezierModalAnchorViewController()
  }

  func updateUIViewController(_ anchor: BezierModalAnchorViewController, context: Context) {
    let coordinator = context.coordinator
    coordinator.environment = context.environment
    coordinator.onDismiss = self.onDismiss
    coordinator.updatePresentation = { [weak anchor, weak coordinator] in
      guard let anchor, let coordinator, coordinator.isActive else { return }
      self.updatePresentation(from: anchor, coordinator: coordinator)
    }
    anchor.onReady = { [weak coordinator] in coordinator?.updatePresentation?() }
    coordinator.updatePresentation?()
  }

  private func updatePresentation(from anchor: UIViewController, coordinator: Coordinator) {
    if self.isPresented {
      if let hostingController = coordinator.hostingController {
        hostingController.rootView = BezierModalEnvironmentContent(
          content: self.modalContent(), environment: coordinator.environment,
          heightAction: self.heightAction(coordinator: coordinator)
        )
      } else if coordinator.modalController == nil, !coordinator.isDismissing {
        self.present(from: anchor, coordinator: coordinator)
      }
    } else if let modalController = coordinator.modalController, !coordinator.isDismissing {
      coordinator.isDismissing = true
      modalController.dismiss(animated: true) { [weak coordinator] in
        guard let coordinator, coordinator.isActive else { return }
        coordinator.modalController = nil
        coordinator.hostingController = nil
        coordinator.isDismissing = false
        coordinator.onDismiss?()
        coordinator.updatePresentation?()
      }
    }
  }

  private func heightAction(coordinator: Coordinator) -> BezierModalHeightAction {
    BezierModalHeightAction { [weak coordinator] height, animated in
      coordinator?.modalController?.setModalHeight(height, animated: animated)
    }
  }

  static func dismantleUIViewController(_ uiViewController: BezierModalAnchorViewController, coordinator: Coordinator) {
    coordinator.isActive = false
    coordinator.updatePresentation = nil
    coordinator.onDismiss = nil
    uiViewController.onReady = nil
    coordinator.modalController?.dismiss(animated: false)
    coordinator.modalController = nil
    coordinator.hostingController = nil
    coordinator.isDismissing = false
  }

  private func present(from anchor: UIViewController, coordinator: Coordinator) {
    // 최초 갱신은 window 연결보다 빠를 수 있다. 준비 전에는 viewDidAppear 알림을 기다린다.
    guard anchor.view.window != nil else { return }

    let hostingController = UIHostingController(rootView: BezierModalEnvironmentContent(
      content: self.modalContent(), environment: coordinator.environment,
      heightAction: self.heightAction(coordinator: coordinator)
    ))
    hostingController.view.backgroundColor = .clear
    hostingController.sizingOptions = .intrinsicContentSize
    hostingController.ignoreSafeAreaInsets()

    let modalController = BezierModalViewController(contentView: hostingController.view)
    modalController.addChild(hostingController)
    hostingController.didMove(toParent: modalController)

    coordinator.modalController = modalController
    coordinator.hostingController = hostingController

    anchor.present(modalController, animated: true)
  }
}

final class BezierModalAnchorViewController: UIViewController {
  var onReady: (() -> Void)?

  override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    self.onReady?()
  }
}

/// 표시 중인 모달의 카드 높이를 다시 정하는 동작. `bezierModal`·`bezierConfirmModal` 콘텐츠 안에서 `@Environment(\.setBezierModalHeight)`로 읽어 함수처럼 호출한다.
public struct BezierModalHeightAction {
  var setHeight: (CGFloat, Bool) -> Void = { _, _ in }

  /// 모달 카드 높이를 `height`로 다시 정한다. 값은 카드 전체 높이다. safe area 높이를 넘지 않고, 0 이하 값은 무시한다. 모달 밖에서 호출하면 아무 일도 하지 않는다.
  public func callAsFunction(_ height: CGFloat, animated: Bool = true) {
    self.setHeight(height, animated)
  }
}

private struct BezierModalHeightActionKey: EnvironmentKey {
  static let defaultValue = BezierModalHeightAction()
}

extension EnvironmentValues {
  /// 이 뷰가 담긴 모달의 카드 높이를 다시 정하는 동작. 카드는 콘텐츠에 따라 스스로 바뀌지 않는다.
  public internal(set) var setBezierModalHeight: BezierModalHeightAction {
    get { self[BezierModalHeightActionKey.self] }
    set { self[BezierModalHeightActionKey.self] = newValue }
  }
}

struct BezierModalEnvironmentContent<Content: View>: View {
  let content: Content
  let environment: EnvironmentValues
  var heightAction = BezierModalHeightAction()

  var body: some View {
    self.content
      .environment(\.setBezierModalHeight, self.heightAction)
      .environment(\.self, self.environment)
      .frame(minHeight: 0, maxHeight: .infinity, alignment: .top)
  }
}

extension UIHostingController {
  func ignoreSafeAreaInsets() {
    if #available(iOS 16.4, *) {
      self.safeAreaRegions = []
    }
  }
}
