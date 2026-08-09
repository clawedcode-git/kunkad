import SwiftUI
import AppKit

enum AppTheme: String, CaseIterable, Identifiable {
    case system = "System"
    case nord = "Nord"
    case dracula = "Dracula"
    case solarizedDark = "Solarized Dark"
    case sepia = "Sepia"
    
    var id: String { rawValue }
    
    var backgroundColor: NSColor {
        switch self {
        case .system: return .windowBackgroundColor
        case .nord: return NSColor(red: 0.18, green: 0.20, blue: 0.25, alpha: 1.0) // #2e3440
        case .dracula: return NSColor(red: 0.16, green: 0.16, blue: 0.21, alpha: 1.0) // #282a36
        case .solarizedDark: return NSColor(red: 0.0, green: 0.17, blue: 0.21, alpha: 1.0) // #002b36
        case .sepia: return NSColor(red: 0.96, green: 0.93, blue: 0.86, alpha: 1.0) // #fbf0d9
        }
    }
    
    var textColor: NSColor {
        switch self {
        case .system: return .labelColor
        case .nord: return NSColor(red: 0.85, green: 0.87, blue: 0.91, alpha: 1.0) // #eceff4
        case .dracula: return NSColor(red: 0.97, green: 0.97, blue: 0.95, alpha: 1.0) // #f8f8f2
        case .solarizedDark: return NSColor(red: 0.51, green: 0.58, blue: 0.59, alpha: 1.0) // #839496
        case .sepia: return NSColor(red: 0.26, green: 0.22, blue: 0.17, alpha: 1.0) // #43382c
        }
    }
    
    var cssThemeName: String {
        switch self {
        case .system: return "system"
        case .nord: return "nord"
        case .dracula: return "dracula"
        case .solarizedDark: return "solarized-dark"
        case .sepia: return "sepia"
        }
    }
}

class ThemeManager: ObservableObject {
    @Published var currentTheme: AppTheme = .system
}
