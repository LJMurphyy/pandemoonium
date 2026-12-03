import SwiftUI
import WebKit
import CoreHaptics

/// The relay that serves the controller page: ServerURL in Info.plist (Debug builds use the
/// pandemoonium2 test server, Release the main one). To try another relay, launch with
/// `-serverURL http://192.168.x.x:3000/` (Xcode: Scheme > Run > Arguments).
let controllerURL: URL = {
    if let custom = UserDefaults.standard.string(forKey: "serverURL"), let url = URL(string: custom) {
        return url
    }
    if let fromPlist = Bundle.main.object(forInfoDictionaryKey: "ServerURL") as? String, let url = URL(string: fromPlist) {
        return url
    }
    return URL(string: "https://pandemoonium.onrender.com/")!
}()

/// Page background (--bg in style.css), so there is no white flash while loading.
let espresso = Color(red: 0x24 / 255, green: 0x15 / 255, blue: 0x0E / 255)

struct ContentView: View {
    @State private var loading = true
    @State private var failed = false
    @State private var reloadToken = 0

    var body: some View {
        ZStack {
            espresso.ignoresSafeArea()
            ControllerWebView(url: controllerURL, reloadToken: reloadToken, loading: $loading, failed: $failed)
                .ignoresSafeArea() // the page handles safe areas itself (viewport-fit=cover)
                .opacity(loading ? 0 : 1)
            if loading || failed {
                VStack(spacing: 18) {
                    Text("PandeMOOnium")
                        .font(.system(size: 40, weight: .black, design: .rounded))
                        .foregroundStyle(Color(red: 1, green: 0.965, blue: 0.91))
                    if failed {
                        Text("Couldn't reach the server.")
                            .foregroundStyle(Color(red: 0.96, green: 0.85, blue: 0.66))
                        Button("Try again") {
                            failed = false
                            loading = true
                            reloadToken += 1
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Color(red: 1, green: 0.965, blue: 0.91))
                        .foregroundStyle(espresso)
                    } else {
                        ProgressView().tint(.white)
                        Text("Brewing the server… (can take a minute)")
                            .font(.callout)
                            .foregroundStyle(Color(red: 0.72, green: 0.6, blue: 0.51))
                    }
                }
            }
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden) // dim the home indicator while playing
        .preferredColorScheme(.dark)
        #if DEBUG
        .onAppear {
            // Testing shortcut: launch with `-landscape YES` to start sideways (e.g. for simulator screenshots).
            if UserDefaults.standard.bool(forKey: "landscape"),
               let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
                scene.requestGeometryUpdate(.iOS(interfaceOrientations: .landscapeRight))
            }
        }
        #endif
    }
}

struct ControllerWebView: UIViewRepresentable {
    let url: URL
    let reloadToken: Int
    @Binding var loading: Bool
    @Binding var failed: Bool

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.userContentController.add(context.coordinator, name: "haptic")
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        let web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = context.coordinator
        web.uiDelegate = context.coordinator // without this, JS confirm()/alert() silently return Cancel
        web.isOpaque = false
        web.backgroundColor = UIColor(red: 0x24 / 255, green: 0x15 / 255, blue: 0x0E / 255, alpha: 1)
        web.scrollView.isScrollEnabled = false
        web.scrollView.bounces = false
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.allowsLinkPreview = false
        web.allowsBackForwardNavigationGestures = false
        web.load(URLRequest(url: url))
        context.coordinator.lastToken = reloadToken
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {
        if context.coordinator.lastToken != reloadToken {
            context.coordinator.lastToken = reloadToken
            web.load(URLRequest(url: url))
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
        let parent: ControllerWebView
        var lastToken = 0
        private let haptics = Haptics()

        init(_ parent: ControllerWebView) { self.parent = parent }

        // The controller page uses confirm() (e.g. "Leave the round?") and alert(); WKWebView
        // shows nothing for those unless we present them ourselves.
        private func present(_ alert: UIAlertController, from webView: WKWebView) -> Bool {
            guard var top = webView.window?.rootViewController else { return false }
            while let next = top.presentedViewController { top = next }
            top.present(alert, animated: true)
            return true
        }

        func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
            let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(false) })
            alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
            if !present(alert, from: webView) { completionHandler(true) }
        }

        func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
            let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
            if !present(alert, from: webView) { completionHandler() }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            parent.loading = false
            #if DEBUG
            // Testing shortcut: launch with `-joinCode ABC123` to join that room and ready up.
            if let code = UserDefaults.standard.string(forKey: "joinCode"), !autoJoined {
                autoJoined = true
                let safe = String(code.uppercased().filter { $0.isHexDigit })
                let js = "roomCode.value='\(safe)';roomCode.dispatchEvent(new Event('input'));joinForm.requestSubmit();"
                    + "setTimeout(()=>readyBtn.click(),1200);"
                webView.evaluateJavaScript(js)
            }
            // `-tryControls YES`: open the controller test mode straight away.
            if UserDefaults.standard.bool(forKey: "tryControls"), !autoJoined {
                autoJoined = true
                webView.evaluateJavaScript("startSandbox()")
            }
            #endif
        }
        private var autoJoined = false

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            parent.failed = true
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            parent.failed = true
        }

        /// Keep the controller page in the app; anything else opens in Safari.
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if let target = action.request.url, target.host != parent.url.host, action.navigationType == .linkActivated {
                UIApplication.shared.open(target)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }

        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            // The page sends {kind, seconds}; older pages sent just the kind.
            if let body = message.body as? [String: Any] {
                haptics.play(body["kind"] as? String ?? "medium", seconds: (body["seconds"] as? NSNumber)?.doubleValue ?? 0)
            } else {
                haptics.play(message.body as? String ?? "medium", seconds: 0)
            }
        }
    }
}

/// Maps the page's haptic kinds to UIKit feedback generators (kept prepared so taps feel instant),
/// and plays the machine rumble with Core Haptics.
final class Haptics {
    private var engine: CHHapticEngine?
    private var rumblePlayer: CHHapticPatternPlayer?

    private let light = UIImpactFeedbackGenerator(style: .light)
    private let medium = UIImpactFeedbackGenerator(style: .medium)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private let selection = UISelectionFeedbackGenerator()
    private let notify = UINotificationFeedbackGenerator()

    init() {
        [light, medium, heavy, rigid].forEach { $0.prepare() }
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        engine = try? CHHapticEngine()
        engine?.isAutoShutdownEnabled = true
        engine?.resetHandler = { [weak self] in try? self?.engine?.start() }
    }

    /// A machine running, for `seconds`: one continuous rumble with a slight wobble (like a motor).
    /// The mixer uses the full strength, the steamer a softer, duller one. Replaces any rumble playing.
    private func rumble(_ seconds: Double, strength: Float) {
        stopRumble()
        guard let engine, seconds > 0 else { return }
        let duration = min(seconds, 30)
        let event = CHHapticEvent(eventType: .hapticContinuous, parameters: [
            CHHapticEventParameter(parameterID: .hapticIntensity, value: strength),
            CHHapticEventParameter(parameterID: .hapticSharpness, value: strength * 0.4),
        ], relativeTime: 0, duration: duration)
        var points: [CHHapticParameterCurve.ControlPoint] = []
        var t = 0.0
        while t <= duration && points.count < 16 { // a curve holds at most 16 points; repeat curves past that
            points.append(.init(relativeTime: t, value: points.count % 2 == 0 ? 1.0 : 0.75))
            t += 0.12
        }
        var curves: [CHHapticParameterCurve] = []
        var start = 0.0
        while start < duration {
            curves.append(CHHapticParameterCurve(parameterID: .hapticIntensityControl, controlPoints: points, relativeTime: start))
            start += 0.12 * Double(points.count)
        }
        do {
            try engine.start()
            let player = try engine.makePlayer(with: CHHapticPattern(events: [event], parameterCurves: curves))
            try player.start(atTime: CHHapticTimeImmediate)
            rumblePlayer = player
        } catch {
            heavy.impactOccurred()
        }
    }

    /// A firm single tap (pickups, put-downs). Core Haptics at full intensity, so it isn't lost.
    private func tap() {
        guard let engine else { heavy.impactOccurred(); heavy.prepare(); return }
        let event = CHHapticEvent(eventType: .hapticTransient, parameters: [
            CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.55),
        ], relativeTime: 0)
        do {
            try engine.start()
            try engine.makePlayer(with: CHHapticPattern(events: [event], parameters: [])).start(atTime: CHHapticTimeImmediate)
        } catch {
            heavy.impactOccurred(); heavy.prepare()
        }
    }

    private func stopRumble() {
        try? rumblePlayer?.stop(atTime: CHHapticTimeImmediate)
        rumblePlayer = nil
    }

    func play(_ kind: String, seconds: Double) {
        switch kind {
        case "click": tap()
        case "rumble": rumble(seconds, strength: 0.85)       // mixer
        case "rumble_soft": rumble(seconds, strength: 0.4)   // steamer
        case "rumble_stop": stopRumble()
        case "done": stopRumble(); notify.notificationOccurred(.success)
        case "light": light.impactOccurred(); light.prepare()
        case "heavy": heavy.impactOccurred(); heavy.prepare()
        case "rigid": rigid.impactOccurred(); rigid.prepare()
        case "select": selection.selectionChanged()
        case "success": notify.notificationOccurred(.success)
        case "warning": notify.notificationOccurred(.warning)
        case "error": notify.notificationOccurred(.error)
        default: medium.impactOccurred(); medium.prepare()
        }
    }
}
