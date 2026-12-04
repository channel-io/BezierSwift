import Testing
import UIKit
@testable import BezierSwift

@MainActor
private func allDescendants(of view: UIView) -> [UIView] {
  view.subviews + view.subviews.flatMap { allDescendants(of: $0) }
}

@MainActor
private func innerTextField(of input: BezierTextInput) -> UITextField? {
  allDescendants(of: input).compactMap { $0 as? UITextField }.first
}

@MainActor
private func passwordToggleButton(of input: BezierTextInput) -> UIButton? {
  allDescendants(of: input)
    .compactMap { $0 as? UIButton }
    .first { button in
      let image = button.image(for: .normal)
      return image == BezierIcon.view.uiImage || image == BezierIcon.viewOff.uiImage
    }
}

@Suite("BezierTextInput 입력 trait passthrough")
@MainActor
struct BezierTextInputTraitsTests {
  @Test("autocapitalizationType이 내부 텍스트 필드에 전달된다")
  func autocapitalizationPassthrough() throws {
    let input = BezierTextInput()
    input.autocapitalizationType = .none
    let textField = try #require(innerTextField(of: input))
    #expect(textField.autocapitalizationType == .none)
    #expect(input.autocapitalizationType == .none)
  }

  @Test("autocorrectionType이 내부 텍스트 필드에 전달된다")
  func autocorrectionPassthrough() throws {
    let input = BezierTextInput()
    input.autocorrectionType = .no
    let textField = try #require(innerTextField(of: input))
    #expect(textField.autocorrectionType == .no)
  }

  @Test("textContentType이 내부 텍스트 필드에 전달된다")
  func textContentTypePassthrough() throws {
    let input = BezierTextInput()
    input.textContentType = .emailAddress
    let textField = try #require(innerTextField(of: input))
    #expect(textField.textContentType == .emailAddress)
  }

  @Test("isSecureTextEntry가 내부 텍스트 필드에 전달된다")
  func secureTextEntryPassthrough() throws {
    let input = BezierTextInput()
    input.isSecureTextEntry = true
    let textField = try #require(innerTextField(of: input))
    #expect(textField.isSecureTextEntry)
  }
}

@Suite("BezierTextInput passwordToggle")
@MainActor
struct BezierTextInputPasswordToggleTests {
  @Test("기본값에서는 토글 버튼이 숨겨지고 입력값이 가려지지 않는다")
  func hiddenByDefault() throws {
    let input = BezierTextInput()
    let button = try #require(passwordToggleButton(of: input))
    #expect(button.isHidden)
    #expect(input.isSecureTextEntry == false)
  }

  @Test("켜면 버튼이 보이고 입력값이 가려진 채 시작한다")
  func enablingStartsSecure() throws {
    let input = BezierTextInput()
    input.passwordToggle = true
    let button = try #require(passwordToggleButton(of: input))
    #expect(button.isHidden == false)
    #expect(input.isSecureTextEntry)
    #expect(button.image(for: .normal) == BezierIcon.view.uiImage)
  }

  @Test("버튼을 누르면 가림·보임이 전환되고 아이콘이 바뀐다")
  func tapToggles() throws {
    let input = BezierTextInput()
    input.passwordToggle = true
    let button = try #require(passwordToggleButton(of: input))

    button.sendActions(for: .touchUpInside)
    #expect(input.isSecureTextEntry == false)
    #expect(button.image(for: .normal) == BezierIcon.viewOff.uiImage)

    button.sendActions(for: .touchUpInside)
    #expect(input.isSecureTextEntry)
    #expect(button.image(for: .normal) == BezierIcon.view.uiImage)
  }

  @Test("끄면 버튼이 숨겨진다")
  func disablingHidesButton() throws {
    let input = BezierTextInput()
    input.passwordToggle = true
    input.passwordToggle = false
    let button = try #require(passwordToggleButton(of: input))
    #expect(button.isHidden)
  }
}
