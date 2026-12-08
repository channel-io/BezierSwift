import SwiftUI
import Combine
import UIKit
import BezierSwift

enum CatalogBackground: String, CaseIterable, Identifiable {
  case system
  case white
  case black
  case gray

  var id: String { self.rawValue }

  var displayName: String {
    switch self {
    case .system: return "System"
    case .white:  return "White"
    case .black:  return "Black"
    case .gray:   return "Gray"
    }
  }

  var color: Color {
    switch self {
    case .system: return Color(.systemBackground)
    case .white:  return .white
    case .black:  return .black
    case .gray:   return Color(.systemGray5)
    }
  }
}

final class CatalogEnvironment: ObservableObject {
  private static let customTextDescriptor = UIFont(name: "Georgia", size: 16)?.fontDescriptor
  private static let customCodeDescriptor = UIFont(name: "CourierNewPSMT", size: 14)?.fontDescriptor

  @Published var colorScheme: ColorScheme? = nil
  @Published var dynamicTypeSize: DynamicTypeSize = .large
  @Published var background: CatalogBackground = .system

  @Published var usesCustomTextFont = true {
    didSet { self.configureTypography() }
  }

  @Published var usesCustomCodeFont = true {
    didSet { self.configureTypography() }
  }

  init() {
    self.configureTypography()
  }

  private func configureTypography() {
    BezierSwift.configureTypography(.init(
      standard: self.usesCustomTextFont ? Self.customTextDescriptor : nil,
      monospace: self.usesCustomCodeFont ? Self.customCodeDescriptor : nil
    ))
  }
}
