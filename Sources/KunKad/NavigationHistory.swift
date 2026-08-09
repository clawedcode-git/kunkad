import Foundation
import Combine

class NavigationHistory: ObservableObject {
    @Published var backStack: [URL] = []
    @Published var forwardStack: [URL] = []
    @Published var currentURL: URL? = nil
    
    private var isNavigating = false
    
    func navigateTo(url: URL?) {
        guard let url = url else { return }
        if isNavigating {
            isNavigating = false
            return
        }
        
        if let current = currentURL, current != url {
            backStack.append(current)
            forwardStack.removeAll()
        }
        currentURL = url
    }
    
    func goBack() -> URL? {
        guard let previous = backStack.popLast() else { return nil }
        if let current = currentURL {
            forwardStack.append(current)
        }
        isNavigating = true
        currentURL = previous
        return previous
    }
    
    func goForward() -> URL? {
        guard let next = forwardStack.popLast() else { return nil }
        if let current = currentURL {
            backStack.append(current)
        }
        isNavigating = true
        currentURL = next
        return next
    }
    
    var canGoBack: Bool { !backStack.isEmpty }
    var canGoForward: Bool { !forwardStack.isEmpty }
}
