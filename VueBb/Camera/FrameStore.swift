import CoreImage
import Foundation

/// Dernière image caméra + champ de vision associé.
///
/// Écrit depuis la file de capture (`CameraController`), lu depuis le rendu Metal :
/// l'accès est donc protégé par un verrou.
final class FrameStore {
    private let lock = NSLock()
    private var image: CIImage?
    private var fieldOfView: Double?

    /// Dernière image reçue de la caméra (déjà orientée en portrait), ou `nil` avant la première.
    func latestImage() -> CIImage? {
        lock.lock()
        defer { lock.unlock() }
        return image
    }

    /// Champ de vision (en degrés) couvert par le côté court de l'image, si connu.
    func shortSideFieldOfView() -> Double? {
        lock.lock()
        defer { lock.unlock() }
        return fieldOfView
    }

    func update(image: CIImage) {
        lock.lock()
        defer { lock.unlock() }
        self.image = image
    }

    func update(shortSideFieldOfView: Double?) {
        lock.lock()
        defer { lock.unlock() }
        fieldOfView = shortSideFieldOfView
    }

    func clear() {
        lock.lock()
        defer { lock.unlock() }
        image = nil
        fieldOfView = nil
    }
}
