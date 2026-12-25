import AVFoundation
import ServiceManagement
import SwiftUI

struct SetupView: View {
    @ObservedObject var calendar: CalendarService
    let camera: CameraService
    let done: () -> Void

    @State private var login = SMAppService.mainApp.status
    @State private var loginError: String?
    @State private var cameraStatus = AVCaptureDevice.authorizationStatus(for: .video)
    @State private var trusted = YouTubeMusicAX.isTrusted
    @State private var requestedAX = false

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable().frame(width: 56, height: 56)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Set up NotchDeck").font(.title.bold())
                    Text("Hover over the notch to open your widgets.").foregroundStyle(.secondary)
                }
            }

            VStack(spacing: 0) {
                row("power", .green, "Start at Login", "Open NotchDeck when you sign in to your Mac.") {
                    if login == .requiresApproval {
                        Button("Review") { SMAppService.openSystemSettingsLoginItems() }
                    } else {
                        Toggle("Start at Login", isOn: Binding(get: { login == .enabled }, set: setLogin))
                            .labelsHidden().toggleStyle(.switch)
                    }
                }
                Divider()
                row("calendar", .red, "Calendar", "Show today’s events in the deck.") {
                    permission(calendar.authorized) {
                        if calendar.authorized { calendar.openPrivacySettings() }
                        else { calendar.requestAccess() }
                    }
                }
                Divider()
                row("video.fill", .blue, "Camera", "Show a live preview only when you tap Mirror.") {
                    permission(cameraStatus == .authorized, action: requestCamera)
                }
                Divider()
                row("accessibility", .purple, "Accessibility", "Control YouTube Music if system playback is unavailable.") {
                    permission(trusted) {
                        if requestedAX || trusted {
                            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
                        } else {
                            requestedAX = true
                            YouTubeMusicAX.requestTrust()
                        }
                    }
                }
            }
            .padding(.horizontal, 14)
            .background(.quaternary, in: RoundedRectangle(cornerRadius: 15))

            if let loginError {
                Text(loginError).foregroundStyle(.orange).font(.callout)
            } else if login == .requiresApproval {
                Text("Approve NotchDeck in Login Items to finish enabling Start at Login.")
                    .foregroundStyle(.secondary).font(.callout)
            }
            HStack {
                Text("All choices are optional. Change them anytime in\nSettings → Login & Permissions.")
                    .font(.callout).foregroundStyle(.secondary)
                Spacer()
                Button("Done", action: done)
                    .keyboardShortcut(.defaultAction).controlSize(.large)
            }
        }
        .padding(26)
        .padding(.top, 10)
        .frame(width: 524)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear(perform: refresh)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            refresh()
        }
    }

    private func row<Control: View>(_ icon: String, _ color: Color, _ title: String,
                                    _ hint: String, @ViewBuilder control: () -> Control) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white).frame(width: 31, height: 31)
                .background(color.gradient, in: RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline)
                Text(hint).font(.callout).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            control()
        }.padding(.vertical, 13)
    }

    private func permission(_ granted: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            if granted {
                Label("Allowed", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
            } else {
                Text("Allow").frame(width: 56)
            }
        }
        .help(granted ? "Manage in System Settings" : "Request access")
    }

    private func refresh() {
        login = SMAppService.mainApp.status
        cameraStatus = AVCaptureDevice.authorizationStatus(for: .video)
        trusted = YouTubeMusicAX.isTrusted
        calendar.syncPermission()
    }

    private func setLogin(_ enabled: Bool) {
        loginError = nil
        do {
            if enabled { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
        } catch {
            loginError = "Couldn’t change Start at Login. Check that NotchDeck is in Applications and review Login Items in System Settings."
        }
        refresh()
    }

    private func requestCamera() {
        guard cameraStatus == .notDetermined else { camera.openPrivacySettings(); return }
        AVCaptureDevice.requestAccess(for: .video) { _ in
            DispatchQueue.main.async { refresh() }
        }
    }
}
