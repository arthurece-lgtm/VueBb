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
        self.image = image
        lock.unlock()
    }

    func update(shortSideFieldOfView: Double?) {
        lock.lock()
        fieldOfView = shortSideFieldOfView
        lock.unlock()
    }

    func clear() {
        lock.lock()
        image = nil
        lock.unlock()
    }
}
