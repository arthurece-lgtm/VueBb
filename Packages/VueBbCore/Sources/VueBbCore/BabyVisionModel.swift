import Foundation

/// Paramètres de rendu dérivés de l'âge du bébé.
///
/// Toutes les valeurs numériques de ce modèle sont documentées dans le README
/// (§ « Modèle de simulation ») avec leur statut : **S** (issue de la source)
/// ou **H** (hypothèse d'ingénierie, à valider).
public struct BabyVisionParameters: Equatable, Sendable {
    /// Âge simulé, en mois (0 = naissance, 36 = trois ans).
    public let ageMonths: Double
    /// Acuité décimale. 1,0 = adulte (20/20). 1/30 à la naissance (S).
    public let acuity: Double
    /// Saturation relative des couleurs, de 0 (gris) à 1 (couleurs d'un adulte). (H)
    public let saturation: Double

    public init(ageMonths: Double, acuity: Double, saturation: Double) {
        self.ageMonths = ageMonths
        self.acuity = acuity
        self.saturation = saturation
    }

    /// Dénominateur Snellen équivalent (20/x). 20/600 pour une acuité de 1/30.
    public var snellenDenominator: Double { 20.0 / acuity }

    /// Fréquence spatiale limite résolue, en cycles par degré d'angle visuel.
    public var cutoffCyclesPerDegree: Double {
        BabyVisionModel.adultCutoffCyclesPerDegree * acuity
    }

    /// Écart-type (σ) du flou gaussien équivalent, en degrés d'angle visuel. (H)
    public var blurSigmaDegrees: Double {
        BabyVisionModel.contrastAttenuationFactor / cutoffCyclesPerDegree
    }

    /// « 3 % » : netteté relative à celle d'un adulte.
    public var acuityPercentLabel: String {
        "\(Int((acuity * 100).rounded())) %"
    }

    /// « 20/600 ».
    public var snellenLabel: String {
        "20/\(Int(snellenDenominator.rounded()))"
    }

    /// « 20 % » : intensité des couleurs relative à celle d'un adulte.
    public var saturationPercentLabel: String {
        "\(Int((saturation * 100).rounded())) %"
    }
}

/// Modèle de vision du nourrisson, de la naissance à 36 mois, avec effets constants après 12 mois.
public enum BabyVisionModel {

    // MARK: - Constantes du modèle

    public static let minAgeMonths: Double = 0
    public static let maxAgeMonths: Double = 36
    public static let sourceMaxAgeMonths: Double = 12

    /// Acuité à la naissance : « environ 1/30e de celle d'un adulte ». (S)
    public static let birthAcuity: Double = 1.0 / 30.0

    /// Acuité à 12 mois : « se rapproche de celle d'un adulte » → 1,0 par simplification. (H)
    public static let matureAcuity: Double = 1.0

    /// Fréquence limite d'un adulte à 20/20 : 30 cycles par degré (1 minute d'arc par demi-période).
    public static let adultCutoffCyclesPerDegree: Double = 30.0

    /// Facteur du flou gaussien : σ = k / f_c, avec k = √(ln 10 / (2π²)) ≈ 0,3415.
    /// Un flou de ce σ ramène à 10 % le contraste d'un réseau de fréquence f_c. (H)
    public static let contrastAttenuationFactor: Double =
        (log(10.0) / (2.0 * Double.pi * Double.pi)).squareRoot()

    /// Champ de vision (côté court de l'image) supposé quand la caméra ne le fournit pas.
    /// ≈ iPhone grand-angle, format 16:9 portrait. (H)
    public static let defaultShortSideFieldOfViewDegrees: Double = 38.0

    /// Intensité de l'effet : 1× = flou calculé sur l'angle de champ de la caméra ;
    /// 3–4× ≈ équivalent si l'écran est regardé à bout de bras (≈ 11° contre ≈ 38°). Défaut 3×. (H5)
    public static let intensityRange: ClosedRange<Double> = 1.0...5.0
    public static let defaultIntensity: Double = 3.0

    /// Points de contrôle de la saturation (mois → saturation), interpolés linéairement. (H)
    /// Contraintes issues des sources : quasi gris à la naissance mais jamais 0 (source 1 : « pas en noir et
    /// blanc » ; source 2 : « nuances de gris »), rouge/vert de près à 1 mois, bleu/vert à 3 mois, jaune à 4 mois,
    /// couleurs intermédiaires (beige, rose) à 5 mois, toutes les couleurs de base à 6 mois, adulte à 1 an.
    static let saturationKeyframes: [(months: Double, value: Double)] = [
        (0, 0.10), (1, 0.20), (2, 0.30), (3, 0.55), (4, 0.70), (5, 0.85), (6, 0.92), (12, 1.00)
    ]

    // MARK: - Fonctions du modèle

    public static func clampedAge(_ ageMonths: Double) -> Double {
        min(max(ageMonths, minAgeMonths), maxAgeMonths)
    }

    /// Acuité décimale : interpolation géométrique jusqu'à 12 mois, puis valeur constante. (H)
    public static func acuity(ageMonths: Double) -> Double {
        let age = min(max(ageMonths, minAgeMonths), sourceMaxAgeMonths)
        let t = age / sourceMaxAgeMonths
        return birthAcuity * pow(matureAcuity / birthAcuity, t)
    }

    /// Saturation relative à l'âge donné (interpolation linéaire entre points de contrôle). (H)
    public static func saturation(ageMonths: Double) -> Double {
        let age = min(max(ageMonths, minAgeMonths), sourceMaxAgeMonths)
        let keys = saturationKeyframes
        for index in 1..<keys.count where age <= keys[index].months {
            let low = keys[index - 1]
            let high = keys[index]
            let fraction = (age - low.months) / (high.months - low.months)
            return low.value + (high.value - low.value) * fraction
        }
        return keys[keys.count - 1].value
    }

    public static func parameters(ageMonths: Double) -> BabyVisionParameters {
        let age = clampedAge(ageMonths)
        return BabyVisionParameters(
            ageMonths: age,
            acuity: acuity(ageMonths: age),
            saturation: saturation(ageMonths: age)
        )
    }

    // MARK: - Géométrie : angle visuel → pixels

    /// Champ de vision du côté court de l'image, déduit du champ du côté long.
    /// - Parameters:
    ///   - longSideFieldOfViewDegrees: champ horizontal fourni par la caméra (orientation capteur).
    ///   - shortToLongRatio: rapport côté court / côté long de l'image (ex. 720/1280).
    public static func shortSideFieldOfViewDegrees(
        longSideFieldOfViewDegrees: Double,
        shortToLongRatio: Double
    ) -> Double {
        let half = longSideFieldOfViewDegrees * Double.pi / 360.0
        return 2.0 * atan(tan(half) * shortToLongRatio) * 180.0 / Double.pi
    }

    public static func pixelsPerDegree(
        imageShortSidePixels: Double,
        shortSideFieldOfViewDegrees: Double
    ) -> Double {
        imageShortSidePixels / shortSideFieldOfViewDegrees
    }

    /// σ (en degrés) du flou d'un adulte à 20/20. L'image de la caméra est déjà « vue d'adulte » :
    /// on ne retire donc que le flou *supplémentaire* du bébé, ce qui donne 0 à 12 mois.
    public static var adultBlurSigmaDegrees: Double {
        contrastAttenuationFactor / adultCutoffCyclesPerDegree
    }

    /// σ du flou gaussien à appliquer sur l'image, en pixels (0 quand l'acuité est celle d'un adulte).
    public static func blurSigmaPixels(
        parameters: BabyVisionParameters,
        pixelsPerDegree: Double,
        intensity: Double
    ) -> Double {
        let gain = min(max(intensity, intensityRange.lowerBound), intensityRange.upperBound)
        let extraSigmaDegrees = max(parameters.blurSigmaDegrees - adultBlurSigmaDegrees, 0)
        return extraSigmaDegrees * pixelsPerDegree * gain
    }

    // MARK: - Libellés

    /// « Naissance », « 4,5 mois », « 1 an et 6 mois », « 3 ans » (arrondi au demi-mois).
    public static func ageLabel(ageMonths: Double) -> String {
        let age = clampedAge(ageMonths)
        if age < 0.25 { return "Naissance" }
        let rounded = (age * 2).rounded() / 2
        if rounded >= sourceMaxAgeMonths {
            let years = Int(rounded / 12)
            let remainingMonths = rounded - Double(years * 12)
            let yearLabel = years == 1 ? "1 an" : "\(years) ans"
            guard remainingMonths > 0 else { return yearLabel }
            let wholeMonths = Int(remainingMonths.rounded(.down))
            let fraction = remainingMonths == remainingMonths.rounded(.down) ? "" : ",5"
            return "\(yearLabel) et \(wholeMonths)\(fraction) mois"
        }
        let whole = Int(rounded.rounded(.down))
        return rounded == rounded.rounded(.down) ? "\(whole) mois" : "\(whole),5 mois"
    }
}
