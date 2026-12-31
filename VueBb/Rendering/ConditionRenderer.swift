import CoreImage
import CoreImage.CIFilterBuiltins
import VueBbCore

/// Filtres Core Image qui simulent (de façon illustrative) un défaut visuel.
enum ConditionRenderer {

    static func apply(to source: CIImage, rendering: ConditionRendering) -> CIImage {
        let extent = source.extent
        let shortSide = min(extent.width, extent.height)
        var image = source

        // Daltonisme
        if let deficiency = rendering.colorDeficiency, rendering.colorDeficiencySeverity > 0 {
            image = colorDeficiency(image, kind: deficiency, severity: rendering.colorDeficiencySeverity)
        }

        // Flou gaussien (myopie, hypermétropie, presbytie, cataracte)
        let blurSigma = rendering.blurFraction * shortSide
        if blurSigma > 0.05 {
            image = gaussianBlur(image, sigma: blurSigma, extent: extent)
        }

        // Astigmatisme : flou directionnel
        let motionLength = rendering.directionalBlurFraction * shortSide
        if motionLength > 0.05 {
            let filter = CIFilter.motionBlur()
            filter.inputImage = image.clampedToExtent()
            filter.radius = Float(motionLength)
            filter.angle = Float(rendering.directionalBlurAngleDegrees * .pi / 180)
            if let output = filter.outputImage { image = output.cropped(to: extent) }
        }

        // Cataracte : contraste réduit, jaunissement, voile
        if rendering.contrast < 0.999 || rendering.yellowing > 0 || rendering.haze > 0 {
            image = cataractLook(image, rendering: rendering)
        }

        // DMLA : tache centrale floue et sombre
        if rendering.centralScotomaRadiusFraction > 0 {
            image = centralScotoma(image, radius: rendering.centralScotomaRadiusFraction * shortSide, extent: extent)
        }

        // Glaucome : vision en tunnel
        if let tunnel = rendering.tunnelRadiusFraction {
            image = tunnelVision(image, radius: tunnel * shortSide / 2, extent: extent)
        }

        return image
    }

    // MARK: - Briques

    private static func gaussianBlur(_ image: CIImage, sigma: Double, extent: CGRect) -> CIImage {
        let blur = CIFilter.gaussianBlur()
        blur.inputImage = image.clampedToExtent()
        blur.radius = Float(sigma)
        return blur.outputImage?.cropped(to: extent) ?? image
    }

    /// Matrices de dichromatie de Machado et al. (2009), sévérité 1,0 ; interpolées avec l'identité.
    /// Appliquées directement sur les valeurs de l'image (approximation suffisante pour une illustration).
    private static func colorDeficiency(_ image: CIImage, kind: ColorDeficiency, severity: Double) -> CIImage {
        let full: [[Double]]
        switch kind {
        case .protanopia:
            full = [[0.152286, 1.052583, -0.204868], [0.114503, 0.786281, 0.099216], [-0.003882, -0.048116, 1.051998]]
        case .deuteranopia:
            full = [[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.011820, 0.042940, 0.968881]]
        case .tritanopia:
            full = [[1.255528, -0.076749, -0.178779], [-0.078411, 0.930809, 0.147602], [0.004733, 0.691367, 0.303900]]
        }
        let identity: [[Double]] = [[1, 0, 0], [0, 1, 0], [0, 0, 1]]
        let m = (0..<3).map { row in
            (0..<3).map { col in identity[row][col] + (full[row][col] - identity[row][col]) * severity }
        }

        let filter = CIFilter.colorMatrix()
        filter.inputImage = image
        filter.rVector = CIVector(x: m[0][0], y: m[0][1], z: m[0][2], w: 0)
        filter.gVector = CIVector(x: m[1][0], y: m[1][1], z: m[1][2], w: 0)
        filter.bVector = CIVector(x: m[2][0], y: m[2][1], z: m[2][2], w: 0)
        filter.aVector = CIVector(x: 0, y: 0, z: 0, w: 1)
        filter.biasVector = CIVector(x: 0, y: 0, z: 0, w: 0)
        return filter.outputImage ?? image
    }

    private static func cataractLook(_ image: CIImage, rendering: ConditionRendering) -> CIImage {
        var result = image

        let controls = CIFilter.colorControls()
        controls.inputImage = result
        controls.contrast = Float(rendering.contrast)
        controls.brightness = Float(rendering.haze)
        controls.saturation = Float(1 - rendering.yellowing * 0.4)
        if let output = controls.outputImage { result = output }

        if rendering.yellowing > 0 {
            // Réduit le bleu : teinte jaune.
            let filter = CIFilter.colorMatrix()
            filter.inputImage = result
            filter.rVector = CIVector(x: 1, y: 0, z: 0, w: 0)
            filter.gVector = CIVector(x: 0, y: 1 - 0.15 * rendering.yellowing, z: 0, w: 0)
            filter.bVector = CIVector(x: 0, y: 0, z: 1 - 0.6 * rendering.yellowing, w: 0)
            filter.aVector = CIVector(x: 0, y: 0, z: 0, w: 1)
            if let output = filter.outputImage { result = output }
        }
        return result
    }

    /// Masque radial : blanc au centre, noir à l'extérieur, avec un bord adouci.
    private static func radialMask(center: CGPoint, inner: Double, outer: Double, extent: CGRect) -> CIImage {
        let gradient = CIFilter.radialGradient()
        gradient.center = center
        gradient.radius0 = Float(max(inner, 0))
        gradient.radius1 = Float(max(outer, inner + 1))
        gradient.color0 = CIColor(red: 1, green: 1, blue: 1)
        gradient.color1 = CIColor(red: 0, green: 0, blue: 0)
        return (gradient.outputImage ?? CIImage(color: .black)).cropped(to: extent)
    }

    private static func centralScotoma(_ image: CIImage, radius: Double, extent: CGRect) -> CIImage {
        let center = CGPoint(x: extent.midX, y: extent.midY)
        let sigma = radius * 0.35
        var degraded = gaussianBlur(image, sigma: sigma, extent: extent)

        let darken = CIFilter.colorControls()
        darken.inputImage = degraded
        darken.brightness = -0.25
        darken.saturation = 0.5
        if let output = darken.outputImage { degraded = output }

        let mask = radialMask(center: center, inner: radius * 0.6, outer: radius, extent: extent)
        let blend = CIFilter.blendWithMask()
        blend.inputImage = degraded
        blend.backgroundImage = image
        blend.maskImage = mask
        return blend.outputImage?.cropped(to: extent) ?? image
    }

    private static func tunnelVision(_ image: CIImage, radius: Double, extent: CGRect) -> CIImage {
        let center = CGPoint(x: extent.midX, y: extent.midY)
        let mask = radialMask(center: center, inner: radius * 0.8, outer: radius * 1.15, extent: extent)
        let black = CIImage(color: .black).cropped(to: extent)
        let blend = CIFilter.blendWithMask()
        blend.inputImage = image
        blend.backgroundImage = black
        blend.maskImage = mask
        return blend.outputImage?.cropped(to: extent) ?? image
    }
}
