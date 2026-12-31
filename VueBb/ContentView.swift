import SwiftUI
import VueBbCore

struct ContentView: View {
    @StateObject private var camera = CameraController()
    @Environment(\.scenePhase) private var scenePhase

    @State private var ageMonths: Double = 0
    @State private var showOriginal = false
    @State private var showInfo = false
    /// Défaut visuel simulé ; `nil` = vue de bébé (curseur d'âge).
    @State private var condition: VisionCondition?
    @State private var conditionSeverity: Double = VisionCondition.defaultSeverity
    /// Position (dans la vue) du dernier appui de mise au point, pour afficher le carré indicateur.
    @State private var focusPoint: CGPoint?
    /// Taille de la vue contenant l'image, pour le calcul du centre de mise au point.
    @State private var viewSize: CGSize = .zero

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            GeometryReader { proxy in
                MetalPreviewView(
                    frameStore: camera.frameStore,
                    cameraIsLive: camera.status == .running,
                    ageMonths: ageMonths,
                    intensity: BabyVisionModel.defaultIntensity,
                    showOriginal: showOriginal,
                    condition: condition,
                    conditionSeverity: conditionSeverity
                )
                .contentShape(Rectangle())
                // Appui sur l'image : mise au point à cet endroit.
                .onTapGesture { location in
                    focus(at: location, viewSize: proxy.size)
                }
                .overlay {
                    if let focusPoint {
                        Rectangle()
                            .stroke(Color.yellow, lineWidth: 2)
                            .frame(width: 80, height: 80)
                            .position(focusPoint)
                            .allowsHitTesting(false)
                            .transition(.opacity)
                    }
                }
                .onAppear { viewSize = proxy.size }
                .onChange(of: proxy.size) { newSize in viewSize = newSize }
            }
            .ignoresSafeArea()

            VStack(spacing: 12) {
                topBar
                statusBanner
                Spacer()
                if let condition {
                    ConditionPanel(condition: condition, severity: $conditionSeverity) {
                        self.condition = nil
                    }
                } else {
                    ControlPanel(ageMonths: $ageMonths)
                }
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

    // MARK: - Mise au point

    /// Convertit un appui dans la vue (image remplie en « aspect fill ») en point normalisé de l'image portrait.
    private func focus(at location: CGPoint, viewSize: CGSize) {
        guard camera.status == .running, viewSize.width > 0, viewSize.height > 0 else { return }
        let imageSize = CameraController.portraitImageSize
        let scale = max(viewSize.width / imageSize.width, viewSize.height / imageSize.height)
        let x = ((location.x - viewSize.width / 2) / scale + imageSize.width / 2) / imageSize.width
        let y = ((location.y - viewSize.height / 2) / scale + imageSize.height / 2) / imageSize.height
        camera.focus(atPortraitPoint: CGPoint(x: min(max(x, 0), 1), y: min(max(y, 0), 1)))
        showFocusIndicator(at: location)
    }

    /// Affiche brièvement le carré de mise au point (au centre si `location` est nil).
    private func showFocusIndicator(at location: CGPoint?) {
        let point = location ?? CGPoint(x: viewSize.width / 2, y: viewSize.height / 2)
        withAnimation(.easeOut(duration: 0.15)) { focusPoint = point }
        Task {
            try? await Task.sleep(for: .seconds(1))
            withAnimation(.easeIn(duration: 0.3)) {
                if focusPoint == point { focusPoint = nil }
            }
        }
    }

    // MARK: - Barre du haut

    private var topBar: some View {
        HStack(spacing: 10) {
            Text(showOriginal ? "Vue d'adulte (original)" : (condition?.title ?? "Vue de bébé"))
                .font(.footnote.weight(.semibold))
                .padding(.horizontal, 12)
                .frame(height: 36)
                .background(.ultraThinMaterial, in: Capsule())

            Spacer()

            visionMenu

            circleButton(systemName: "scope", label: "Mise au point automatique") {
                camera.resetFocus()
                showFocusIndicator(at: nil)
            }
            .disabled(camera.status != .running)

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

    /// Menu de choix : vue de bébé ou défaut visuel (myopie, presbytie, daltonisme…).
    private var visionMenu: some View {
        Menu {
            Button {
                condition = nil
            } label: {
                Label("Vue de bébé", systemImage: condition == nil ? "checkmark" : "figure.and.child.holdinghands")
            }
            Divider()
            ForEach(VisionCondition.allCases) { item in
                Button {
                    condition = item
                } label: {
                    if condition == item {
                        Label(item.title, systemImage: "checkmark")
                    } else {
                        Text(item.title)
                    }
                }
            }
        } label: {
            Image(systemName: "eyeglasses")
                .frame(width: 44, height: 44)
                .background(.ultraThinMaterial, in: Circle())
        }
        .accessibilityLabel("Choisir le type de vision")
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
