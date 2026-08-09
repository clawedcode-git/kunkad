import SwiftUI
import WebKit

struct PreviewView: NSViewRepresentable {
    @Binding var markdown: String
    var pdfExportTrigger: PDFExportTrigger?
    var themeName: String = "system"
    var onSelectInternalNote: ((String) -> Void)? = nil
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    func makeNSView(context: Context) -> WKWebView {
        let preferences = WKPreferences()
        let configuration = WKWebViewConfiguration()
        configuration.preferences = preferences
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.setValue(false, forKey: "drawsBackground")
        webView.navigationDelegate = context.coordinator
        
        if let htmlURL = Bundle.module.url(forResource: "preview", withExtension: "html") {
            webView.loadFileURL(htmlURL, allowingReadAccessTo: htmlURL.deletingLastPathComponent())
        } else {
            print("Error: Could not locate preview.html resource in module bundle.")
        }
        
        context.coordinator.webView = webView
        return webView
    }
    
    func updateNSView(_ nsView: WKWebView, context: Context) {
        context.coordinator.parent = self
        context.coordinator.updateMarkdownText()
        context.coordinator.updateTheme(themeName)
        
        if let trigger = pdfExportTrigger, trigger.shouldExport, let url = trigger.targetURL {
            context.coordinator.exportPDF(to: url)
            trigger.reset()
        }
    }
    
    class Coordinator: NSObject, WKNavigationDelegate {
        var parent: PreviewView
        var webView: WKWebView?
        private var isLoaded = false
        
        init(_ parent: PreviewView) {
            self.parent = parent
        }
        
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            isLoaded = true
            updateMarkdownText()
            updateTheme(parent.themeName)
        }
        
        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if let url = navigationAction.request.url, url.scheme == "kunkad-note" {
                let noteTitle = url.host ?? url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
                let decoded = noteTitle.removingPercentEncoding ?? noteTitle
                parent.onSelectInternalNote?(decoded)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }
        
        func updateMarkdownText() {
            guard isLoaded, let webView = webView else { return }
            let escapedMarkdown = escapeForJSON(parent.markdown)
            let jsCode = "updateContent(\(escapedMarkdown));"
            webView.evaluateJavaScript(jsCode, completionHandler: nil)
        }
        
        func updateTheme(_ themeName: String) {
            guard isLoaded, let webView = webView else { return }
            let jsCode = "setTheme('\(themeName)');"
            webView.evaluateJavaScript(jsCode, completionHandler: nil)
        }
        
        private func escapeForJSON(_ text: String) -> String {
            guard let data = try? JSONEncoder().encode(text),
                  let jsonString = String(data: data, encoding: .utf8) else {
                return "\"\""
            }
            return jsonString
        }
        
        func exportPDF(to url: URL) {
            guard let webView = webView else { return }
            DispatchQueue.main.async {
                let printInfo = NSPrintInfo.shared
                printInfo.jobDisposition = .save
                printInfo.dictionary()[NSPrintInfo.AttributeKey.jobSavingURL] = url
                printInfo.paperSize = NSSize(width: 612, height: 792)
                printInfo.topMargin = 36
                printInfo.bottomMargin = 36
                printInfo.leftMargin = 36
                printInfo.rightMargin = 36
                
                let printOp = webView.printOperation(with: printInfo)
                printOp.showsPrintPanel = false
                printOp.showsProgressPanel = false
                printOp.run()
            }
        }
    }
}

class PDFExportTrigger: ObservableObject {
    @Published var shouldExport = false
    var targetURL: URL?
    
    func trigger(url: URL) {
        self.targetURL = url
        self.shouldExport = true
    }
    
    func reset() {
        self.shouldExport = false
        self.targetURL = nil
    }
}
