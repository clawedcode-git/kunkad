import SwiftUI

struct PublishingView: View {
    let markdownText: String
    let fileTitle: String
    @Environment(\.dismiss) private var dismiss
    
    @State private var targetPlatform: String = "Substack / Webhook"
    @State private var endpointURL: String = "https://your-blog.com/api/publish"
    @State private var publishStatus: String = "draft"
    @State private var tags: String = "markdown, article"
    @State private var isPublishing: Bool = false
    @State private var alertMessage: String? = nil
    
    let platforms = ["Substack / Webhook", "WordPress REST API", "Medium Draft"]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "paperplane.fill")
                    .foregroundColor(.accentColor)
                Text("Publish Document")
                    .font(.system(size: 16, weight: .bold))
                Spacer()
                Button("Cancel") { dismiss() }
                    .buttonStyle(.plain)
                    .foregroundColor(.secondary)
            }
            
            Divider()
            
            VStack(alignment: .leading, spacing: 12) {
                Text("Target Platform")
                    .font(.system(size: 12, weight: .semibold))
                Picker("Platform", selection: $targetPlatform) {
                    ForEach(platforms, id: \.self) { platform in
                        Text(platform).tag(platform)
                    }
                }
                .pickerStyle(.segmented)
                
                Text("Endpoint / API Webhook URL")
                    .font(.system(size: 12, weight: .semibold))
                TextField("URL", text: $endpointURL)
                    .textFieldStyle(.roundedBorder)
                
                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Status")
                            .font(.system(size: 12, weight: .semibold))
                        Picker("Status", selection: $publishStatus) {
                            Text("Draft").tag("draft")
                            Text("Published").tag("publish")
                        }
                        .pickerStyle(.menu)
                    }
                    
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Tags (comma separated)")
                            .font(.system(size: 12, weight: .semibold))
                        TextField("Tags", text: $tags)
                            .textFieldStyle(.roundedBorder)
                    }
                }
            }
            
            Divider()
            
            HStack {
                if let message = alertMessage {
                    Text(message)
                        .font(.system(size: 11))
                        .foregroundColor(message.contains("Success") ? .green : .red)
                }
                Spacer()
                Button(action: publishArticle) {
                    HStack {
                        if isPublishing {
                            ProgressView().controlSize(.small)
                        } else {
                            Image(systemName: "arrow.up.circle.fill")
                        }
                        Text("Publish Now")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(isPublishing || endpointURL.isEmpty)
            }
        }
        .padding(20)
        .frame(width: 450)
    }
    
    private func publishArticle() {
        guard let url = URL(string: endpointURL) else {
            alertMessage = "Invalid URL endpoint."
            return
        }
        
        isPublishing = true
        alertMessage = nil
        
        let payload: [String: Any] = [
            "title": fileTitle,
            "content": markdownText,
            "status": publishStatus,
            "tags": tags.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        ]
        
        guard let jsonData = try? JSONSerialization.data(withJSONObject: payload) else {
            isPublishing = false
            alertMessage = "Failed to serialize JSON payload."
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = jsonData
        
        URLSession.shared.dataTask(with: request) { _, response, error in
            DispatchQueue.main.async {
                isPublishing = false
                if let error = error {
                    alertMessage = "Publish error: \(error.localizedDescription)"
                } else if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode >= 200 && httpResponse.statusCode < 300 {
                    alertMessage = "Successfully published to \(targetPlatform)!"
                } else {
                    alertMessage = "Received response code from server."
                }
            }
        }.resume()
    }
}
