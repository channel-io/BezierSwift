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
  static let customTextFont = UIFont(name: "Georgia", size: 16)
  static let customCodeFont = UIFont(name: "CourierNewPSMT", size: 14)

  @Published var colorScheme: ColorScheme? = nil
  @Published var dynamicTypeSize: DynamicTypeSize = .large
  @Published var background: CatalogBackground = .system

  @Published var usesCustomTextFont = true {
    didSet { BezierSwift.setFont(self.usesCustomTextFont ? Self.customTextFont : nil) }
  }

  @Published var usesCustomCodeFont = true {
    didSet { BezierSwift.setMonospaceFont(self.usesCustomCodeFont ? Self.customCodeFont : nil) }
  }

  init() {
    BezierSwift.setFont(Self.customTextFont)
    BezierSwift.setMonospaceFont(Self.customCodeFont)
  }
}
