import SwiftUI

/// Camera mirror: a tile that turns into a mirrored preview when tapped.
struct MirrorWidget: View {
    @Environment(\.deckAccent) private var accent
    @ObservedObject var camera: CameraService

    var body: some View {
        Group {
            if camera.isShowing { preview } else { startButton }
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .padding(.horizontal, 8)
        .padding(.top, 4)
        .padding(.bottom, 14)
    }

    private var preview: some View {
        ZStack(alignment: .topTrailing) {
            CameraPreview(session: camera.session, cornerRadius: 16)
                .scaleEffect(x: -1, y: 1)

            if !camera.running {
                VStack(spacing: 6) {
                    ProgressView().controlSize(.small)
                    Text(camera.failed ? "Camera unavailable" : "Starting…")
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            Button(action: camera.stop) {
                Image(systemName: "xmark")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 18, height: 18)
                    .background(Circle().fill(.black.opacity(0.5)))
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .padding(7)
            .help("Stop mirroring")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.fill)
    }

    private var startButton: some View {
        Button(action: camera.start) {
            VStack(spacing: 9) {
                ZStack {
                    Image(systemName: "viewfinder")
                        .font(.system(size: 41, weight: .light))
                        .foregroundStyle(camera.denied ? Theme.textSecondary : accent)
                    Image(systemName: camera.denied ? "video.slash.fill" : "person.fill")
                        .font(.system(size: 21))
                        .foregroundStyle(.white.opacity(0.85))
                }
                Text(camera.denied ? "No access" : "Mirror")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(RadialGradient(colors: [accent.opacity(0.18), Theme.fill],
                                       center: UnitPoint(x: 0.5, y: 0.4), startRadius: 0, endRadius: 88))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.divider))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .help(camera.denied ? "Camera access is off — open System Settings › Privacy" : "Start mirroring")
    }
}
