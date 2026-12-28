import AppKit

/// Lets the menu bar item open its menu while another app is in full screen.
///
/// macOS does not show the menu of a regular (Dock) app over another app's full-screen Space, but it does for
/// an accessory app. So the app is an accessory only while such a Space is in front, where the Dock is hidden
/// anyway, and a regular app the rest of the time.
@MainActor
final class FullScreenMenuPolicy {
    static let shared = FullScreenMenuPolicy()

    private init() {
        for name in [NSWorkspace.activeSpaceDidChangeNotification, NSWorkspace.didActivateApplicationNotification] {
            NSWorkspace.shared.notificationCenter.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.update() }
            }
        }
    }

    nonisolated static func policy(fullScreenSpace: Bool, appIsActive: Bool) -> NSApplication.ActivationPolicy {
        fullScreenSpace && !appIsActive ? .accessory : .regular
    }

    private func update() {
        let wanted = Self.policy(fullScreenSpace: ActiveSpace.isFullScreen, appIsActive: NSApp.isActive)
        guard NSApp.activationPolicy() != wanted else { return }
        NSApp.setActivationPolicy(wanted)
    }
}

/// AppKit has no public way to ask whether the Space in front is a full-screen one, so this looks up the
/// CoreGraphics calls at run time. If they ever go away, the answer is false and the app stays a regular app.
private enum ActiveSpace {
    private typealias MainConnection = @convention(c) () -> Int32
    private typealias GetActiveSpace = @convention(c) (Int32) -> UInt64
    private typealias GetSpaceType = @convention(c) (Int32, UInt64) -> Int32

    private static let fullScreenType: Int32 = 4

    private static let calls: (MainConnection, GetActiveSpace, GetSpaceType)? = {
        let defaultHandle = UnsafeMutableRawPointer(bitPattern: -2) // RTLD_DEFAULT
        guard let connection = dlsym(defaultHandle, "CGSMainConnectionID"),
              let space = dlsym(defaultHandle, "CGSGetActiveSpace"),
              let type = dlsym(defaultHandle, "CGSSpaceGetType") else { return nil }
        return (unsafeBitCast(connection, to: MainConnection.self),
                unsafeBitCast(space, to: GetActiveSpace.self),
                unsafeBitCast(type, to: GetSpaceType.self))
    }()

    static var isFullScreen: Bool {
        guard let (connection, space, type) = calls else { return false }
        let id = connection()
        return type(id, space(id)) == fullScreenType
    }
}
