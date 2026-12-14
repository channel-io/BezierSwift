import SwiftUI
import UIKit
import BezierSwift

struct TypographyCatalog: View {
  @State private var renderer: CatalogVariant = .swiftUI

  var body: some View {
    CatalogScreen(title: "Typography") {
      TypographyControls(renderer: self.$renderer)
      TypographyPreview(renderer: self.renderer)

      ForEach(TypographyTokenGroup.all) { group in
        TypographyTokenSection(group: group, renderer: self.renderer)
      }
    }
  }
}

private struct TypographyControls: View {
  @Binding var renderer: CatalogVariant
  @EnvironmentObject private var environment: CatalogEnvironment

  var body: some View {
    VStack(spacing: 10) {
      self.fontPicker("General", customName: "Georgia", selection: self.$environment.usesCustomTextFont)
      self.fontPicker("Code", customName: "Courier New", selection: self.$environment.usesCustomCodeFont)
      LabeledSegmented(label: "Renderer", selection: self.$renderer, options: [.swiftUI, .uiKit])
    }
  }

  private func fontPicker(_ label: String, customName: String, selection: Binding<Bool>) -> some View {
    HStack(spacing: 8) {
      Text(label)
        .font(.caption)
        .foregroundStyle(.secondary)
        .frame(width: 72, alignment: .leading)
        .accessibilityHidden(true)
      Picker(label, selection: selection) {
        Text("System").tag(false)
        Text(customName).tag(true)
      }
      .pickerStyle(.segmented)
      .accessibilityIdentifier("typography-font-\(label.lowercased())")
    }
  }
}

private struct TypographyPreview: View {
  let renderer: CatalogVariant

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text("Preview")
        .font(.caption.weight(.semibold))
        .foregroundStyle(.secondary)
        .accessibilityAddTraits(.isHeader)

      TypographySample(text: "Type in focus.", token: .displayLarge, renderer: self.renderer)
      TypographySample(
        text: "The quick brown fox jumps over the lazy dog.",
        token: .textLarge(),
        renderer: self.renderer
      )
      Divider().padding(.vertical, 4)
      TypographySample(text: "let font = \"Bezier\"", token: .codeMedium, renderer: self.renderer)
    }
    .padding(16)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
  }
}

private struct TypographyTokenSection: View {
  let group: TypographyTokenGroup
  let renderer: CatalogVariant

  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      Text(self.group.name)
        .font(.headline)
        .accessibilityAddTraits(.isHeader)

      ForEach(self.group.tokens) { spec in
        VStack(alignment: .leading, spacing: 4) {
          Text(spec.name)
            .font(.caption.monospaced())
          Text(
            "\(spec.token.fontSize.formatted()) pt · \(spec.token.lineHeight.formatted()) pt line · System \(spec.defaultWeight)"
          )
          .font(.caption2)
          .foregroundStyle(.secondary)

          TypographySample(
            text: spec.token.isMonospace ? "let font = \"Bezier\"" : "The quick brown fox",
            token: spec.token,
            renderer: self.renderer
          )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 4)
        Divider()
      }
    }
  }
}

private struct TypographySample: View {
  let text: String
  let token: BTSemanticToken
  let renderer: CatalogVariant
  @EnvironmentObject private var environment: CatalogEnvironment

  var body: some View {
    let usesCustomFont = self.token.isMonospace
      ? self.environment.usesCustomCodeFont
      : self.environment.usesCustomTextFont

    switch self.renderer {
    case .swiftUI:
      Text(self.text)
        .applyBezierFontStyle(self.token, semanticColorToken: .textNeutralDefault)
        .id(usesCustomFont)

    case .uiKit:
      let attributedText = NSAttributedString(string: self.text, attributes: self.token.sizeAttributes())
      UIKitWrap<UILabel>({
        let label = UILabel()
        label.numberOfLines = 0
        label.textColor = .label
        return label
      }, update: { label in
        label.attributedText = attributedText
      })
      .accessibilityHint(usesCustomFont ? "Custom font" : "System font")
    }
  }
}

private struct TypographyTokenGroup: Identifiable {
  let name: String
  let tokens: [TypographyTokenSpec]
  var id: String { self.name }

  static let all: [Self] = [
    .init(name: "Display", tokens: [
      .init("display-large", .displayLarge),
      .init("display-medium", .displayMedium),
    ]),
    .init(name: "Heading", tokens: [
      .init("heading-xlarge", .headingXLarge),
      .init("heading-large", .headingLarge),
      .init("heading-medium", .headingMedium),
      .init("heading-small", .headingSmall),
      .init("heading-xsmall", .headingXSmall),
      .init("heading-xxsmall", .headingXXSmall),
    ]),
    .init(name: "Text", tokens: [
      ("text-xxlarge", BTSemanticToken.textXXLarge()),
      ("text-xlarge", .textXLarge()),
      ("text-large", .textLarge()),
      ("text-medium", .textMedium()),
      ("text-small", .textSmall()),
      ("text-xsmall", .textXSmall()),
      ("text-xxsmall", .textXXSmall()),
    ].flatMap { TypographyTokenSpec.weightVariants($0.0, $0.1) }),
    .init(name: "Label", tokens: [
      .init("label-large", .labelLarge),
      .init("label-medium", .labelMedium),
      .init("label-small", .labelSmall),
    ]),
    .init(name: "Caption", tokens: [
      ("caption-medium", BTSemanticToken.captionMedium()),
      ("caption-small", .captionSmall()),
    ].flatMap { TypographyTokenSpec.weightVariants($0.0, $0.1) }),
    .init(name: "Code", tokens: [
      .init("code-medium", .codeMedium, defaultWeight: "Regular"),
      .init("code-small", .codeSmall, defaultWeight: "Regular"),
    ]),
  ]
}

private struct TypographyTokenSpec: Identifiable {
  let name: String
  let token: BTSemanticToken
  let defaultWeight: String
  var id: String { "\(self.name)-\(self.defaultWeight)" }

  init(_ name: String, _ token: BTSemanticToken, defaultWeight: String = "Bold") {
    self.name = name
    self.token = token
    self.defaultWeight = defaultWeight
  }

  static func weightVariants(_ name: String, _ regular: BTSemanticToken) -> [Self] {
    [.init(name, regular, defaultWeight: "Regular"), .init(name, regular.boldPair)]
  }
}
