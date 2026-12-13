import AppKit
import ApplicationServices
import AVFoundation
import Speech

enum PrivacyPane: String, CaseIterable {
    case accessibility = "Privacy_Accessibility"
    case screenRecording = "Privacy_ScreenCapture"
    case microphone = "Privacy_Microphone"
    case speechRecognition = "Privacy_SpeechRecognition"

    var title: String {
        switch self {
        case .accessibility: "Accessibility"
        case .screenRecording: "Screen Recording"
        case .microphone: "Microphone"
        case .speechRecognition: "Speech Recognition"
        }
    }

    // Query the running process each time. A previous ad hoc build can have
    // the same bundle identifier and a different macOS permission decision.
    var isGranted: Bool {
        switch self {
        case .accessibility: AXIsProcessTrusted()
        case .screenRecording: CGPreflightScreenCaptureAccess()
        case .microphone: AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
        case .speechRecognition: SFSpeechRecognizer.authorizationStatus() == .authorized
        }
    }

    static func grantedPermissions(check: (PrivacyPane) -> Bool = { $0.isGranted }) -> Set<PrivacyPane> {
        Set(allCases.filter(check))
    }

    @MainActor
    func requestIfNeeded() async {
        switch self {
        case .accessibility:
            GlobalTriggerManager.requestAccessibilityTrustIfNeeded()
        case .screenRecording:
            if !isGranted { _ = CGRequestScreenCaptureAccess() }
        case .microphone:
            _ = await SpeechTranscriptionService.requestMicrophonePermission()
        case .speechRecognition:
            _ = await SpeechTranscriptionService.requestSpeechPermission()
        }
    }

    // A permission request can return immediately after an earlier decision.
    // Always navigate separately, even when access is already granted.
    @MainActor
    func open(using launch: (URL) -> Bool = { NSWorkspace.shared.open($0) }) -> Bool {
        let privacy = "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension"
        for path in ["\(privacy)?\(rawValue)", "x-apple.systempreferences:com.apple.preference.security?\(rawValue)"] {
            if let url = URL(string: path), launch(url) {
                return true
            }
        }
        if let url = URL(string: privacy) {
            _ = launch(url)
        }
        return false
    }
}
