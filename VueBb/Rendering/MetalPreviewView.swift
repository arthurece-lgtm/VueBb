import CoreImage
import MetalKit
import SwiftUI
import VueBbCore

/// Affiche, en plein écran et sur le GPU, la vue de bébé : image caméra → filtres Core Image → Metal.
struct MetalPreviewView: UIViewRepresentable {
    let frameStore: FrameStore
    /// `true` si le flux caméra est actif ; sinon on affiche l'image de démonstration.
    let cameraIsLive: Bool
    let ageMonths: Double
    let intensity: Double
    /// `true` : montre l'image d'origine (comparaison « œil d'adulte »).
    let showOriginal: Bool
    /// Défaut visuel simulé ; `nil` = vue de bébé (selon l'âge).
    let condition: VisionCondition?
    let conditionSeverity: Double

    func makeCoordinator() -> Renderer {
        Renderer(frameStore: frameStore)
    }

    func makeUIView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: context.coordinator.device)
        view.delegate = context.coordinator
        view.framebufferOnly = false           // requis pour que Core Image écrive dans la texture
        view.colorPixelFormat = .bgra8Unorm
        view.preferredFramesPerSecond = 30
        view.enableSetNeedsDisplay = false
        view.isPaused = false
        view.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
        return view
    }

    func updateUIView(_ uiView: MTKView, context: Context) {
        context.coordinator.state = Renderer.State(
            ageMonths: ageMonths,
            intensity: intensity,
            showOriginal: showOriginal,
            useDemoScene: !cameraIsLive,
            condition: condition,
            conditionSeverity: conditionSeverity
        )
    }

    // MARK: - Rendu

    final class Renderer: NSObject, MTKViewDelegate {

        struct State {
            var ageMonths: Double = 0
            var intensity: Double = BabyVisionModel.defaultIntensity
            var showOriginal = false
            var useDemoScene = false
            var condition: VisionCondition?
            var conditionSeverity: Double = VisionCondition.defaultSeverity
        }

        /// Mis à jour depuis le thread principal (`updateUIView`) et lu dans `draw(in:)`,
        /// que `MTKView` appelle aussi sur le thread principal.
        var state = State()

        let device: MTLDevice?
        private let commandQueue: MTLCommandQueue?
        private let ciContext: CIContext
        private let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        private let frameStore: FrameStore

        /// `CIContext.render(_:to:)` sur une texture Metal gère déjà la différence d'origine
        /// (Core Image en bas à gauche, Metal en haut à gauche) : aucun retournement manuel
        /// n'est nécessaire, sinon l'image apparaît à l'envers.
        private static let flipVertically = false

        init(frameStore: FrameStore) {
            self.frameStore = frameStore
            let device = MTLCreateSystemDefaultDevice()
            self.device = device
            self.commandQueue = device?.makeCommandQueue()
            if let device {
                self.ciContext = CIContext(mtlDevice: device)
            } else {
                self.ciContext = CIContext()
            }
            super.init()
        }

        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

        func draw(in view: MTKView) {
            guard let commandQueue,
                  let drawable = view.currentDrawable,
                  let commandBuffer = commandQueue.makeCommandBuffer() else { return }

            let drawableSize = view.drawableSize
            guard drawableSize.width > 0, drawableSize.height > 0 else { return }

            let liveImage = state.useDemoScene ? nil : frameStore.latestImage()
            let source = liveImage ?? DemoScene.image

            let output: CIImage
            if state.showOriginal {
                output = source
            } else if let condition = state.condition {
                let rendering = condition.rendering(severity: state.conditionSeverity)
                output = ConditionRenderer.apply(to: source, rendering: rendering)
            } else {
                let parameters = BabyVisionModel.parameters(ageMonths: state.ageMonths)
                let fieldOfView = (liveImage != nil ? frameStore.shortSideFieldOfView() : nil)
                    ?? BabyVisionModel.defaultShortSideFieldOfViewDegrees
                let pixelsPerDegree = BabyVisionModel.pixelsPerDegree(
                    imageShortSidePixels: Double(min(source.extent.width, source.extent.height)),
                    shortSideFieldOfViewDegrees: fieldOfView
                )
                let sigma = BabyVisionModel.blurSigmaPixels(
                    parameters: parameters,
                    pixelsPerDegree: pixelsPerDegree,
                    intensity: state.intensity
                )
                output = BabyVisionRenderer.apply(to: source, parameters: parameters, blurSigmaPixels: sigma)
            }

            let fitted = Self.aspectFill(output, into: drawableSize)
            ciContext.render(
                fitted,
                to: drawable.texture,
                commandBuffer: commandBuffer,
                bounds: CGRect(origin: .zero, size: drawableSize),
                colorSpace: colorSpace
            )
            commandBuffer.present(drawable)
            commandBuffer.commit()
        }

        /// Remplit `size` en conservant les proportions (recadrage centré), avec retournement vertical éventuel.
        private static func aspectFill(_ image: CIImage, into size: CGSize) -> CIImage {
            let extent = image.extent
            let scale = max(size.width / extent.width, size.height / extent.height)
            let scaledWidth = extent.width * scale
            let scaledHeight = extent.height * scale

            var transform = CGAffineTransform(translationX: -extent.origin.x, y: -extent.origin.y)
                .concatenating(CGAffineTransform(scaleX: scale, y: scale))
                .concatenating(CGAffineTransform(translationX: (size.width - scaledWidth) / 2,
                                                 y: (size.height - scaledHeight) / 2))
            if flipVertically {
                transform = transform
                    .concatenating(CGAffineTransform(scaleX: 1, y: -1))
                    .concatenating(CGAffineTransform(translationX: 0, y: size.height))
            }
            return image.transformed(by: transform)
        }
    }
}
