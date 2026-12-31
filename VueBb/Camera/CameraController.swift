import AVFoundation
import Combine
import CoreImage
import VueBbCore

/// Gère la session de capture : autorisation, caméra arrière/avant, flux d'images.
///
/// Les images sont déposées dans `frameStore` ; le rendu Metal vient les y lire.
final class CameraController: NSObject, ObservableObject {

    enum Status: Equatable {
        case idle          // pas encore démarré
        case running       // flux d'images actif
        case denied        // autorisation refusée ou restreinte
        case unavailable   // aucune caméra utilisable (ex. simulateur)
    }

    @Published private(set) var status: Status = .idle
    @Published private(set) var position: AVCaptureDevice.Position = .back

    let frameStore = FrameStore()

    // Format de sortie fixe : 1280×720 capteur (paysage) → 720×1280 une fois tourné en portrait.
    static let longSide = 1280.0
    static let shortSide = 720.0
    /// Dimensions de l'image portrait produite (largeur × hauteur).
    static let portraitImageSize = CGSize(width: shortSide, height: longSide)

    private let session = AVCaptureSession()
    private let output = AVCaptureVideoDataOutput()
    private let sessionQueue = DispatchQueue(label: "app.vuebb.camera.session")
    private let outputQueue = DispatchQueue(label: "app.vuebb.camera.output")
    private var isConfigured = false  // accédé uniquement depuis `sessionQueue`

    // MARK: - Cycle de vie

    func start() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            startSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    if granted {
                        self?.startSession()
                    } else {
                        self?.status = .denied
                    }
                }
            }
        case .denied, .restricted:
            status = .denied
        @unknown default:
            status = .denied
        }
    }

    func stop() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if self.session.isRunning { self.session.stopRunning() }
            self.frameStore.clear()
        }
    }

    func switchCamera() {
        let newPosition: AVCaptureDevice.Position = (position == .back) ? .front : .back
        sessionQueue.async { [weak self] in
            guard let self, self.isConfigured,
                  let device = Self.camera(for: newPosition),
                  let newInput = try? AVCaptureDeviceInput(device: device) else { return }

            let oldInputs = self.session.inputs
            self.session.beginConfiguration()
            oldInputs.forEach { self.session.removeInput($0) }
            if self.session.canAddInput(newInput) {
                self.session.addInput(newInput)
                self.applyConnectionSettings(position: newPosition)
            } else {
                oldInputs.forEach { self.session.addInput($0) }  // retour à l'état précédent
            }
            self.session.commitConfiguration()

            let applied = self.session.inputs.contains(newInput)
            if applied {
                self.updateFieldOfView(device: device)
                // Nouvelle caméra : retour au point par défaut (centre).
                self.configure(device) { Self.applyAutoFocus(on: device, at: Self.centerPoint) }
            }
            DispatchQueue.main.async { self.position = applied ? newPosition : self.position }
        }
    }

    // MARK: - Mise au point

    /// Met au point (et règle l'exposition) sur un point de l'image portrait affichée.
    /// - Parameter point: coordonnées normalisées (0…1) dans l'image portrait, origine en haut à gauche.
    func focus(atPortraitPoint point: CGPoint) {
        sessionQueue.async { [weak self] in
            guard let self, let device = self.session.inputs
                .compactMap({ ($0 as? AVCaptureDeviceInput)?.device }).first else { return }

            // Image portrait → repère du capteur (paysage, non tourné), où (0,0) est en haut à gauche.
            // Caméra frontale : l'image est en miroir, donc l'axe horizontal est inversé.
            let devicePoint = device.position == .front
                ? CGPoint(x: point.y, y: point.x)
                : CGPoint(x: point.y, y: 1 - point.x)

            self.configure(device) { Self.applyAutoFocus(on: device, at: devicePoint) }
        }
    }

    /// Revient à la mise au point automatique continue, au centre de l'image (point par défaut).
    func resetFocus() {
        sessionQueue.async { [weak self] in
            guard let self, let device = self.session.inputs
                .compactMap({ ($0 as? AVCaptureDeviceInput)?.device }).first else { return }
            self.configure(device) { Self.applyAutoFocus(on: device, at: Self.centerPoint) }
        }
    }

    private static let centerPoint = CGPoint(x: 0.5, y: 0.5)

    /// Mise au point et exposition **automatiques en continu** autour de `devicePoint` :
    /// l'appareil refait la mise au point tout seul si la scène change, en privilégiant ce point.
    /// À appeler dans `configure(_:_:)` (périphérique verrouillé).
    private static func applyAutoFocus(on device: AVCaptureDevice, at devicePoint: CGPoint) {
        if device.isFocusPointOfInterestSupported { device.focusPointOfInterest = devicePoint }
        if device.isFocusModeSupported(.continuousAutoFocus) {
            device.focusMode = .continuousAutoFocus
        } else if device.isFocusModeSupported(.autoFocus) {
            device.focusMode = .autoFocus
        }
        if device.isExposurePointOfInterestSupported { device.exposurePointOfInterest = devicePoint }
        if device.isExposureModeSupported(.continuousAutoExposure) {
            device.exposureMode = .continuousAutoExposure
        }
    }

    private func configure(_ device: AVCaptureDevice, _ changes: () -> Void) {
        do {
            try device.lockForConfiguration()
            changes()
            device.unlockForConfiguration()
        } catch {
            // Verrouillage impossible : on garde le réglage actuel.
        }
    }

    // MARK: - Configuration (sur sessionQueue)

    private func startSession() {
        let wantedPosition = position
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if !self.isConfigured {
                guard self.configure(position: wantedPosition) else {
                    DispatchQueue.main.async { self.status = .unavailable }
                    return
                }
            }
            if !self.session.isRunning { self.session.startRunning() }
            DispatchQueue.main.async { self.status = .running }
        }
    }

    private func configure(position: AVCaptureDevice.Position) -> Bool {
        session.beginConfiguration()
        defer { session.commitConfiguration() }

        session.sessionPreset = .hd1280x720

        guard let device = Self.camera(for: position),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else { return false }
        session.addInput(input)

        output.alwaysDiscardsLateVideoFrames = true
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        output.setSampleBufferDelegate(self, queue: outputQueue)
        guard session.canAddOutput(output) else { return false }
        session.addOutput(output)

        applyConnectionSettings(position: position)
        updateFieldOfView(device: device)
        // Par défaut : mise au point automatique continue, centrée.
        self.configure(device) { Self.applyAutoFocus(on: device, at: Self.centerPoint) }
        isConfigured = true
        return true
    }

    private func applyConnectionSettings(position: AVCaptureDevice.Position) {
        guard let connection = output.connection(with: .video) else { return }

        // Portrait uniquement (l'app est verrouillée en portrait).
        if #available(iOS 17.0, *) {
            if connection.isVideoRotationAngleSupported(90) { connection.videoRotationAngle = 90 }
        } else if connection.isVideoOrientationSupported {
            connection.videoOrientation = .portrait
        }

        // Effet « miroir » pour la caméra frontale, comme l'app Appareil photo.
        if connection.isVideoMirroringSupported {
            connection.automaticallyAdjustsVideoMirroring = false
            connection.isVideoMirrored = (position == .front)
        }
    }

    /// Calcule le champ de vision du côté court de l'image portrait (voir README : H4).
    private func updateFieldOfView(device: AVCaptureDevice) {
        let longSideFOV = Double(device.activeFormat.videoFieldOfView)
        guard longSideFOV > 0 else {
            frameStore.update(shortSideFieldOfView: nil)
            return
        }
        let fov = BabyVisionModel.shortSideFieldOfViewDegrees(
            longSideFieldOfViewDegrees: longSideFOV,
            shortToLongRatio: Self.shortSide / Self.longSide
        )
        frameStore.update(shortSideFieldOfView: fov)
    }

    private static func camera(for position: AVCaptureDevice.Position) -> AVCaptureDevice? {
        AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position)
    }
}

// MARK: - Flux vidéo

extension CameraController: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput,
                       didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        frameStore.update(image: CIImage(cvPixelBuffer: pixelBuffer))
    }
}
