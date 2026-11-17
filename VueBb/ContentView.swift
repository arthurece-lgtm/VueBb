import SwiftUI
import VueBbCore

struct ContentView: View {
    @StateObject private var camera = CameraController()
    @Environment(\.scenePhase) private var scenePhase

    @State private var ageMonths: Double = 0
    @State private var intensity: Double = BabyVisionModel.defaultIntensity
    @State private var showOriginal = false
    @State private var showInfo = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            MetalPreviewView(
                frameStore: camera.frameStore,
                cameraIsLive: camera.status == .running,
                ageMonths: ageMonths,
                intensity: intensity,
                showOriginal: showOriginal
            )
            .ignoresSafeArea()

            VStack(spacing: 12) {
                topBar
                statusBanner
                Spacer()
                ControlPanel(ageMonths: $ageMonths, intensity: $intensity)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
        }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            camera.start()
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .onChange(of: scenePhase) { phase in
            switch phase {
            case .active: camera.start()
            case .background: camera.stop()
            default: break
            }
        }
        .sheet(isPresented: $showInfo) { InfoSheet() }
    }

    // MARK: - Barre du haut

    private var topBar: some View {
        HStack(spacing: 10) {
            Text(showOriginal ? "Vue d'adulte (original)" : "Vue de bébé")
                .font(.footnote.weight(.semibold))
                .padding(.horizontal, 12)
                .frame(height: 36)
                .background(.ultraThinMaterial, in: Capsule())

            Spacer()

            circleButton(systemName: "arrow.triangle.2.circlepath.camera", label: "Changer de caméra") {
                camera.switchCamera()
            }
            .disabled(camera.status != .running)

            // Maintenir appuyé pour comparer avec l'image d'origine.
            Image(systemName: "eye")
                .frame(width: 44, height: 44)
                .background(.ultraThinMaterial, in: Circle())
                .onLongPressGesture(minimumDuration: 0, maximumDistance: 100, pressing: { isPressing in
                    showOriginal = isPressing
                }, perform: {})
                .accessibilityLabel("Maintenir pour voir l'image d'origine")
                .accessibilityAddTraits(.isButton)

            circleButton(systemName: "info.circle", label: "À propos") {
                showInfo = true
            }
        }
        .padding(.top, 4)
    }

    private func circleButton(systemName: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .frame(width: 44, height: 44)
                .background(.ultraThinMaterial, in: Circle())
        }
        .accessibilityLabel(label)
    }

    // MARK: - Bandeau d'état de la caméra

    @ViewBuilder
    private var statusBanner: some View {
        switch camera.status {
        case .denied:
            banner("Accès à la caméra refusé : image de démonstration affichée.", actionTitle: "Réglages") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
        case .unavailable:
            banner("Caméra indisponible : image de démonstration affichée.", actionTitle: nil, action: nil)
        case .idle, .running:
            EmptyView()
        }
    }

    private func banner(_ message: String, actionTitle: String?, action: (() -> Void)?) -> some View {
        HStack(spacing: 8) {
            Text(message).font(.footnote)
            Spacer(minLength: 0)
            if let actionTitle, let action {
                Button(actionTitle, action: action).font(.footnote.weight(.semibold))
            }
        }
        .padding(10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
