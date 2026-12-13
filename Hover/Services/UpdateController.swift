import AppKit
import Foundation

@MainActor
final class UpdateController: ObservableObject {
    @Published private(set) var isChecking = false

    // The public site carries version metadata only. Never open a download
    // URL supplied by the feed or install code outside the purchase channel.
    private struct Release: Decodable {
        let version: String
    }

    static func latestVersion(from data: Data) -> String? {
        guard let version = try? JSONDecoder().decode(Release.self, from: data).version,
              version.range(of: #"\A[0-9]{1,5}\.[0-9]{1,5}\.[0-9]{1,5}\z"#, options: .regularExpression) != nil else {
            return nil
        }
        return version
    }

    func checkForUpdates() {
        guard !isChecking,
              let url = URL(string: "https://hoverformac.com/updates.json"),
              let installed = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String else {
            return
        }
        isChecking = true
        Task {
            defer { isChecking = false }
            let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 12)
            let alert = NSAlert()
            alert.messageText = "Hover \(installed)"
            let instructions = "Use the download link in your purchase email for the latest installer. For help, contact hey@hoverformac.com."
            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                if (response as? HTTPURLResponse)?.statusCode == 200,
                   let version = Self.latestVersion(from: data) {
                    if version.compare(installed, options: .numeric) == .orderedDescending {
                        alert.messageText = "Hover \(version) is available"
                        alert.informativeText = "You have Hover \(installed). \(instructions)"
                    } else {
                        alert.informativeText = "You’re up to date."
                    }
                } else {
                    alert.informativeText = "Version information is unavailable. \(instructions)"
                }
            } catch {
                alert.informativeText = "Couldn’t reach Hover’s website. Check your connection and try again. \(instructions)"
            }
            NSApp.activate(ignoringOtherApps: true)
            alert.runModal()
        }
    }
}
