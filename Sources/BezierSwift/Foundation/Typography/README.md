# Bezier Typography V3

## 개요

Bezier Typography V3는 크로스 플랫폼 공통 명세 기반의 시멘틱 토큰 체계입니다. 22개 토큰이 6개 카테고리로 구성되며, UI 역할에 따라 토큰을 선택합니다.

## 토큰 구조

### 2-tier 위계

- **Global Token** (`BTGlobalToken`) — internal
  - FontSize, LineHeight, LetterSpacing 원시 값
  - 외부 노출 없음, Semantic Token 내부에서만 참조
- **Semantic Token** (`BTSemanticToken`) — public
  - Global Token을 조합한 22개 시멘틱 토큰

### 카테고리별 토큰

| 카테고리 | 토큰 | 용도 | Weight |
|---------|------|------|--------|
| **Display** | `displayLarge`, `displayMedium` | 대시보드 숫자, KPI | 700 고정 |
| **Heading** | `headingXLarge` ~ `headingXXSmall` (6개) | 페이지/섹션 제목 | 700 고정 |
| **Text** | `textXXLarge` ~ `textXXSmall` (7개) | 본문, 설명, 메시지 | 기본 400, bold 700 |
| **Label** | `labelLarge` ~ `labelSmall` (3개) | 버튼, 탭, 필드 라벨 | 700 고정 |
| **Caption** | `captionMedium`, `captionSmall` | 타임스탬프, 헬퍼 텍스트 | 기본 400, bold 700 |
| **Code** | `codeMedium`, `codeSmall` | 코드 블록, 인라인 코드 | 400 고정, monospace |

### 기본 시스템 폰트의 굵기

iOS는 **400(Regular) / 700(Bold) 이진 체계**를 사용합니다.

- **고정 weight** (Display, Heading, Label, Code): weight가 토큰에 내장되어 있어 별도 지정 불가
- **가변 weight** (Text, Caption): `weight` 파라미터로 `.regular`(기본) 또는 `.bold` 선택

```swift
.textMedium()              // Regular (400)
.textMedium(weight: .bold) // Bold (700)
```

---

## 사용 가이드

### 앱에서 폰트 설정

앱 초기화 시점에 메인 액터에서 일반·코드 폰트 설정을 한 번 전달합니다. 첫 BezierSwift 화면을 만들거나 타이포그래피를 조회하기 전에 호출하면, 처음 렌더링할 때부터 설정한 폰트를 사용합니다.

```swift
let typography = BezierTypographyConfiguration(
  standard: brandFont.fontDescriptor,
  monospace: brandCodeFont.fontDescriptor
)
BezierSwift.configureTypography(typography)

let bodyFont = BTSemanticToken.textMedium().uiFont
let codeFont = BTSemanticToken.codeSmall.uiFont
```

BezierSwift는 등록한 디스크립터에 각 토큰의 크기를 적용합니다. 굵기는 디스크립터 지정 방식에 따라 다릅니다.

| 디스크립터 | 굵기 |
|---|---|
| 패밀리 지정 `UIFontDescriptor(fontAttributes: [.family: "Brand Sans"])` | 토큰의 굵기에 맞는 페이스(가변 폰트는 축 값)를 사용합니다 |
| 페이스 지정 `brandFont.fontDescriptor` | 모든 토큰이 등록한 페이스로 표시됩니다 |

400·700 토큰을 구분해 표시하려면 패밀리를 지정합니다. 일반 폰트와 코드 폰트는 각각 `nil`을 지정해 기본 시스템 폰트를 사용할 수 있습니다.

### 실행 중 폰트 변경

`configureTypography(_:)`를 다시 호출하면 두 설정이 함께 교체되고 다음 폰트 조회나 스타일 생성부터 적용됩니다. 코드 폰트만 기본값으로 되돌리려면 현재 일반 폰트 설정을 다시 전달합니다.

```swift
BezierSwift.configureTypography(.init(standard: typography.standard))
```

두 폰트를 모두 기본값으로 복원하려면 `BezierSwift.configureTypography(.init())`을 호출합니다.

이미 가져온 `Font`, `UIFont`, `NSAttributedString`과 화면에 적용된 스타일은 생성 당시 설정을 유지합니다. 표시 중인 화면의 갱신은 사용처가 담당합니다. 앱에서 SwiftUI 스타일을 다시 구성하거나 UIKit 뷰에 새 폰트나 속성 문자열을 적용합니다. BezierExamples의 `Typography` 화면에서 두 방식을 확인할 수 있습니다.

### SwiftUI — 텍스트 스타일 적용

```swift
// 기본
Text("메시지 본문")
  .applyBezierFontStyle(.textMedium(), semanticColorToken: .textNeutralDefault)

// Bold 강조
Text("중요한 텍스트")
  .applyBezierFontStyle(.textMedium(weight: .bold), semanticColorToken: .textNeutralDefault)

// 섹션 제목
Text("설정")
  .applyBezierFontStyle(.headingSmall, semanticColorToken: .textNeutralDefault)

// 버튼 라벨
Text("전송")
  .applyBezierFontStyle(.labelLarge, semanticColorToken: .textNeutralDefault)

// 타임스탬프
Text("오후 3:42")
  .applyBezierFontStyle(.captionMedium(), semanticColorToken: .textNeutralLighter)
```

### UIKit — NSAttributedString 생성

```swift
// 단일 스타일
let attributed = BTSemanticToken.textMedium()
  .attributedString(component, text: "안녕하세요", semanticColorToken: .textNeutralDefault)

// 태그 폰트 (<b>, <u> 파싱)
let tagged = BTSemanticToken.textMedium()
  .attributedString(
    component,
    text: "<b>홍길동</b>님이 초대했습니다",
    semanticColorToken: .textNeutralDefault,
    hasTagProperty: true  // <b> → boldPair 자동 적용
  )
```

### UIKit — UILabel/UITextView에 font 설정

```swift
label.font = BTSemanticToken.textMedium().uiFont
textView.font = BTSemanticToken.codeMedium.uiFont
```

### UIKit — Attribute 딕셔너리

UITextView, UITextField 등에서 attribute를 직접 설정할 때:

```swift
// 색상 포함
let attrs = BTSemanticToken.textMedium()
  .attributes(component, semanticColorToken: .textNeutralDefault)
textView.typingAttributes = attrs

// 색상 없이 (사이즈 계산용)
let size = NSAttributedString(
  string: text,
  attributes: BTSemanticToken.textMedium().sizeAttributes()
).boundingRect(
  with: maxSize,
  options: [.usesLineFragmentOrigin, .usesFontLeading],
  context: nil
).size
```

### UIKit — 태그 폰트 직접 호출

`attributedString(hasTagProperty:)`로 충분하지만, normal/bold 토큰을 다르게 지정해야 하는 경우:

```swift
let attributed = "Hello <b>World</b>".applyBezierTagFont(
  component,
  normalToken: .textMedium(),
  normalColor: .textNeutralDefault,
  boldToken: .textMedium(weight: .bold),
  boldColor: .textNeutralDefault
)
```

### 레이아웃 계산

```swift
// 높이 계산
let cellHeight = BTSemanticToken.labelLarge.lineHeight + verticalPadding

// constraint 설정
label.snp.makeConstraints {
  $0.height.equalTo(BTSemanticToken.textSmall().lineHeight)
}
```

---

## 프로퍼티 목록

| 프로퍼티 | 타입 | 설명 |
|---------|------|------|
| `fontSize` | `CGFloat` | 폰트 크기 (pt) |
| `lineHeight` | `CGFloat` | 줄 높이 (pt) |
| `letterSpacing` | `CGFloat` | 자간 (pt) |
| `resolvedWeight` | `BTFontWeight` | 해석된 weight (.regular/.bold) |
| `boldPair` | `BTSemanticToken` | bold 버전 토큰 (Text/Caption은 weight 변경, 나머지는 self) |
| `isMonospace` | `Bool` | monospace 여부 |
| `font` | `Font` | SwiftUI Font |
| `uiFont` | `UIFont` | UIKit UIFont |
| `lineSpacing` | `CGFloat` | SwiftUI `.lineSpacing()` modifier용 |
| `verticalPadding` | `CGFloat` | lineSpacing/2, 상하 패딩 |

## 메서드 목록

| 메서드 | 반환 | 설명 |
|--------|------|------|
| `attributedString(_:text:semanticColorToken:alignment:lineBreakMode:hasTagProperty:)` | `NSAttributedString` | 완성된 attributed string |
| `attributedString(_:text:semanticColor:alignment:lineBreakMode:hasTagProperty:)` | `NSAttributedString` | SemanticColor 버전 |
| `attributes(_:semanticColorToken:alignment:lineBreakMode:)` | `[NSAttributedString.Key: Any]` | attribute 딕셔너리 |
| `sizeAttributes(alignment:lineBreakMode:)` | `[NSAttributedString.Key: Any]` | 색상 없는 사이즈 계산용 |
| `View.applyBezierFontStyle(_:semanticColorToken:)` | `some View` | SwiftUI modifier |
| `View.applyBezierFontStyle(_:semanticColor:)` | `some View` | SemanticColor 버전 |
| `String.applyBezierTagFont(_:normalToken:normalColor:boldToken:boldColor:alignment:lineBreakMode:)` | `NSAttributedString` | 태그 폰트 — BCSemanticToken 색상 버전 |
| `String.applyBezierTagFont(_:normalToken:normalColor:boldToken:boldColor:alignment:lineBreakMode:)` | `NSAttributedString` | 태그 폰트 — SemanticColor 색상 버전 |
