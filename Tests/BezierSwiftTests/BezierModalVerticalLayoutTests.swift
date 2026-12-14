import CoreGraphics
import Testing
@testable import BezierSwift

@Suite("BezierModal 키보드 대응 위치 계산")
struct BezierModalVerticalLayoutTests {
  private func originY(
    height: CGFloat,
    center: CGFloat = 300,
    top: CGFloat = 50,
    bottom: CGFloat = 550,
    focus: CGRect? = nil,
    action: CGRect? = nil
  ) -> CGFloat {
    BezierModalVerticalLayout.originY(
      modalHeight: height, preferredCenterY: center,
      availableTop: top, availableBottom: bottom,
      focusRect: focus, actionRect: action
    )
  }

  @Test("남은 높이에 들어가면 선호 중심에 맞춘다")
  func centersWhenFits() {
    #expect(originY(height: 200) == 200)
  }

  @Test("들어가더라도 사용 가능 영역 밖으로 나가지 않게 clamp한다")
  func clampsInsideAvailableArea() {
    #expect(originY(height: 200, center: 100) == 50)
    #expect(originY(height: 200, center: 500) == 350)
  }

  @Test("넘치고 조건이 없으면 center를 맞춘다")
  func centersWhenOverflowWithoutConstraints() {
    #expect(originY(height: 700) == -50)
  }

  @Test("넘칠 때 포커스 영역이 위로 가려지면 영역 상단으로 내린다")
  func keepsFocusVisibleAtTop() {
    let focus = CGRect(x: 0, y: 20, width: 100, height: 40)
    #expect(originY(height: 700, focus: focus) == 50 - (20 - BezierModalVerticalLayout.focusPadding))
  }

  @Test("넘칠 때 포커스 영역이 아래로 가려지면 영역 하단에 맞춘다")
  func keepsFocusVisibleAtBottom() {
    let focus = CGRect(x: 0, y: 650, width: 100, height: 40)
    #expect(originY(height: 700, focus: focus) == 550 - (690 + BezierModalVerticalLayout.focusPadding))
  }

  @Test("넘칠 때 액션 영역의 하단을 키보드 위로 올린다")
  func keepsActionAreaVisible() {
    let action = CGRect(x: 0, y: 600, width: 320, height: 100)
    #expect(originY(height: 700, action: action) == -150)
  }

  @Test("포커스와 액션이 함께 들어가면 둘 다 보이게 한다")
  func keepsBothVisible() {
    let focus = CGRect(x: 0, y: 400, width: 100, height: 40)
    let action = CGRect(x: 0, y: 600, width: 320, height: 100)
    #expect(originY(height: 700, focus: focus, action: action) == -150)
  }
}

extension BezierModalVerticalLayoutTests {
  @Test("포커스와 액션이 함께 못 들어가면 액션 영역을 먼저 고정한다")
  func pinsActionAreaWhenBothDoNotFit() {
    let focus = CGRect(x: 0, y: 100, width: 100, height: 360)
    let action = CGRect(x: 0, y: 470, width: 320, height: 118)
    let y = BezierModalVerticalLayout.originY(
      modalHeight: 588, preferredCenterY: 300, availableTop: 62, availableBottom: 546,
      focusRect: focus, actionRect: action
    )
    #expect(y + action.maxY <= 546)
  }

  @Test("액션 영역이 가용 높이보다 커도 하단을 키보드 위에 고정한다")
  func pinsActionBottomWhenActionExceedsAvailable() {
    let action = CGRect(x: 0, y: 332, width: 320, height: 168)
    let y = BezierModalVerticalLayout.originY(
      modalHeight: 500, preferredCenterY: 52, availableTop: 0, availableBottom: 104,
      focusRect: nil, actionRect: action
    )
    #expect(y + action.maxY == 104)
  }
}
