import SwiftUI
import UIKit

/// Attaches a true 3-finger simultaneous tap recognizer (`numberOfTouchesRequired = 3`)
/// to the hosting `UIWindow` without interfering with single-finger drags or taps.
struct ThreeFingerTapInstaller: UIViewRepresentable {
    let onThreeFingerTap: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onThreeFingerTap: onThreeFingerTap)
    }

    func makeUIView(context: Context) -> HostProbeView {
        let view = HostProbeView()
        view.isUserInteractionEnabled = false
        view.onAttachToWindow = { [weak coordinator = context.coordinator] window in
            coordinator?.install(on: window)
        }
        return view
    }

    func updateUIView(_ uiView: HostProbeView, context: Context) {
        context.coordinator.onThreeFingerTap = onThreeFingerTap
    }

    final class HostProbeView: UIView {
        var onAttachToWindow: ((UIWindow?) -> Void)?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            onAttachToWindow?(window)
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var onThreeFingerTap: () -> Void
        private weak var attachedWindow: UIWindow?
        private var recognizer: UITapGestureRecognizer?

        init(onThreeFingerTap: @escaping () -> Void) {
            self.onThreeFingerTap = onThreeFingerTap
        }

        func install(on window: UIWindow?) {
            guard let window, attachedWindow !== window else { return }
            if let old = recognizer, let oldWin = attachedWindow {
                oldWin.removeGestureRecognizer(old)
            }
            let tap = UITapGestureRecognizer(target: self, action: #selector(handleThreeFingerTap))
            tap.numberOfTouchesRequired = 3
            tap.numberOfTapsRequired = 1
            tap.cancelsTouchesInView = false
            tap.delaysTouchesBegan = false
            tap.delegate = self
            window.addGestureRecognizer(tap)
            attachedWindow = window
            recognizer = tap
        }

        @objc private func handleThreeFingerTap() {
            onThreeFingerTap()
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            true
        }
    }
}
