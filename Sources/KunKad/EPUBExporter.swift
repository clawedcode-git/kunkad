import Foundation

class EPUBExporter {
    static func exportToEPUB(markdownText: String, title: String, saveURL: URL) -> Bool {
        let htmlBody = markdownToHTML(markdownText)
        
        let containerXML = """
        <?xml version="1.0"?>
        <container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
           <rootfiles>
              <rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/>
           </rootfiles>
        </container>
        """
        
        let contentOPF = """
        <?xml version="1.0" encoding="UTF-8"?>
        <package xmlns="http://www.idpf.org/2007/opf" unique-identifier="BookID" version="2.0">
            <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
                <dc:title>\(title)</dc:title>
                <dc:language>en</dc:language>
                <dc:creator>KunKad Author</dc:creator>
            </metadata>
            <manifest>
                <item id="ncx" href="toc.ncx" media-type="application/x-dtbncx+xml"/>
                <item id="chapter1" href="chapter1.html" media-type="application/xhtml+xml"/>
            </manifest>
            <spine toc="ncx">
                <itemref idref="chapter1"/>
            </spine>
        </package>
        """
        
        let chapterHTML = """
        <?xml version="1.0" encoding="utf-8"?>
        <!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.1//EN" "http://www.w3.org/TR/xhtml11/DTD/xhtml11.dtd">
        <html xmlns="http://www.w3.org/1999/xhtml">
        <head>
            <title>\(title)</title>
            <style>
                body { font-family: sans-serif; line-height: 1.6; padding: 20px; }
                h1, h2, h3 { color: #333; }
            </style>
        </head>
        <body>
            \(htmlBody)
        </body>
        </html>
        """
        
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let oebpsDir = tempDir.appendingPathComponent("OEBPS")
        let metaDir = tempDir.appendingPathComponent("META-INF")
        
        do {
            try FileManager.default.createDirectory(at: oebpsDir, withIntermediateDirectories: true)
            try FileManager.default.createDirectory(at: metaDir, withIntermediateDirectories: true)
            
            try "application/epub+zip".write(to: tempDir.appendingPathComponent("mimetype"), atomically: true, encoding: .ascii)
            try containerXML.write(to: metaDir.appendingPathComponent("container.xml"), atomically: true, encoding: .utf8)
            try contentOPF.write(to: oebpsDir.appendingPathComponent("content.opf"), atomically: true, encoding: .utf8)
            try chapterHTML.write(to: oebpsDir.appendingPathComponent("chapter1.html"), atomically: true, encoding: .utf8)
            
            // Zip directory into .epub file
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/zip")
            process.arguments = ["-r", "-X", saveURL.path, "mimetype", "META-INF", "OEBPS"]
            process.currentDirectoryURL = tempDir
            try process.run()
            process.waitUntilExit()
            
            return process.terminationStatus == 0
        } catch {
            print("Error exporting EPUB: \(error.localizedDescription)")
            return false
        }
    }
    
    private static func markdownToHTML(_ md: String) -> String {
        var result = ""
        let lines = md.components(separatedBy: .newlines)
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("# ") {
                result += "<h1>\(trimmed.dropFirst(2))</h1>"
            } else if trimmed.hasPrefix("## ") {
                result += "<h2>\(trimmed.dropFirst(3))</h2>"
            } else if trimmed.hasPrefix("### ") {
                result += "<h3>\(trimmed.dropFirst(4))</h3>"
            } else if trimmed.isEmpty {
                result += "<br/>"
            } else {
                result += "<p>\(trimmed)</p>"
            }
        }
        return result
    }
}
