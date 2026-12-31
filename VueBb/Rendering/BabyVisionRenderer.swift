import CoreImage
import CoreImage.CIFilterBuiltins
import VueBbCore

/// Chaîne de filtres Core Image qui transforme une image « adulte » en vue de bébé.
///
/// Itération 1 : acuité (flou gaussien) + couleurs (saturation).
/// Les itérations suivantes (couleurs sélectives, mouvement, profondeur…) s'ajoutent ici :
/// voir README § « Feuille de route ».
enum BabyVisionRenderer {

    /// Applique la chaîne de filtres « vision de bébé » à l'image source.
    /// - Parameters:
    ///   - source: image d'origine (origine Core Image en bas à gauche, orientée en portrait).
    ///   - parameters: paramètres issus de `BabyVisionModel` pour l'âge simulé.
    ///   - blurSigmaPixels: σ du flou, déjà converti en pixels de `source`.
    static func apply(to source: CIImage,
                      parameters: BabyVisionParameters,
                      blurSigmaPixels: Double) -> CIImage {
        let extent = source.extent
        var image = source

        // 1. Acuité : flou gaussien. On étend les bords avant le flou pour éviter un halo transparent,
        //    puis on recadre sur l'étendue d'origine.
        if blurSigmaPixels > 0.05 {
            let blur = CIFilter.gaussianBlur()
            blur.inputImage = image.clampedToExtent()
            blur.radius = Float(blurSigmaPixels)
            if let blurred = blur.outputImage {
                image = blurred.cropped(to: extent)
            }
        }

        // 2. Couleurs : saturation réduite selon l'âge.
        let colors = CIFilter.colorControls()
        colors.inputImage = image
        colors.saturation = Float(parameters.saturation)
        colors.brightness = 0
        colors.contrast = 1
        if let desaturated = colors.outputImage {
            image = desaturated
        }

        return image
    }
}
