import Foundation

/// Défauts visuels simulables, à titre **illustratif** (voir README § « Défauts visuels »).
///
/// L'app ne connaît pas la distance des objets : myopie, hypermétropie et presbytie sont donc rendues
/// par un flou **uniforme** (pas de netteté « de près » ou « de loin »). Aucune valeur n'est une mesure médicale.
public enum VisionCondition: String, CaseIterable, Identifiable, Equatable, Sendable {
    case myopia
    case hyperopia
    case presbyopia
    case astigmatism
    case protanopia
    case deuteranopia
    case tritanopia
    case cataract
    case maculaDegeneration
    case glaucoma

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .myopia: return "Myopie"
        case .hyperopia: return "Hypermétropie"
        case .presbyopia: return "Presbytie"
        case .astigmatism: return "Astigmatisme"
        case .protanopia: return "Daltonisme — rouge (protanopie)"
        case .deuteranopia: return "Daltonisme — vert (deutéranopie)"
        case .tritanopia: return "Daltonisme — bleu (tritanopie)"
        case .cataract: return "Cataracte"
        case .maculaDegeneration: return "DMLA"
        case .glaucoma: return "Glaucome"
        }
    }

    /// Courte explication affichée dans l'app (avec la limite de la simulation).
    public var summary: String {
        switch self {
        case .myopia:
            return "Les objets éloignés sont flous. Simulé par un flou uniforme : l'app ne connaît pas la distance des objets."
        case .hyperopia:
            return "Flou, surtout de près, et fatigue visuelle. Simulé par un léger flou uniforme."
        case .presbyopia:
            return "Après 40–45 ans, la vision de près devient floue. Simulé par un flou uniforme modéré."
        case .astigmatism:
            return "Les contours sont dédoublés ou étirés dans une direction. Simulé par un flou directionnel."
        case .protanopia:
            return "Rouge mal perçu (absence de cônes sensibles au rouge). Les rouges paraissent sombres, verdâtres ou bruns."
        case .deuteranopia:
            return "Vert mal perçu (absence de cônes sensibles au vert). Confusion entre rouges, verts et bruns."
        case .tritanopia:
            return "Bleu mal perçu (rare). Confusion entre bleu et vert, jaune et rose."
        case .cataract:
            return "Opacification du cristallin : image trouble, contraste réduit, teintes jaunies."
        case .maculaDegeneration:
            return "Atteinte du centre de la rétine : tache floue et sombre au centre du regard."
        case .glaucoma:
            return "Perte du champ visuel périphérique : vision « en tunnel »."
        }
    }

    /// Paramètres de rendu pour une sévérité de 0 (aucun effet) à 1 (maximale).
    public func rendering(severity: Double) -> ConditionRendering {
        let s = Self.clampedSeverity(severity)
        var result = ConditionRendering()
        switch self {
        case .myopia:
            result.blurFraction = 0.012 * s
        case .hyperopia:
            result.blurFraction = 0.006 * s
        case .presbyopia:
            result.blurFraction = 0.008 * s
        case .astigmatism:
            result.directionalBlurFraction = 0.02 * s
            result.directionalBlurAngleDegrees = 45
        case .protanopia:
            result.colorDeficiency = .protanopia
            result.colorDeficiencySeverity = s
        case .deuteranopia:
            result.colorDeficiency = .deuteranopia
            result.colorDeficiencySeverity = s
        case .tritanopia:
            result.colorDeficiency = .tritanopia
            result.colorDeficiencySeverity = s
        case .cataract:
            result.blurFraction = 0.008 * s
            result.contrast = 1 - 0.45 * s
            result.yellowing = 0.5 * s
            result.haze = 0.12 * s
        case .maculaDegeneration:
            result.centralScotomaRadiusFraction = 0.08 + 0.17 * s
        case .glaucoma:
            // Rayon du champ conservé : 0,8 (léger) → 0,2 (sévère), en fraction du côté court.
            result.tunnelRadiusFraction = 0.8 - 0.6 * s
        }
        return result
    }

    public static let severityRange: ClosedRange<Double> = 0.0...1.0
    public static let defaultSeverity: Double = 0.6

    public static func clampedSeverity(_ severity: Double) -> Double {
        min(max(severity, severityRange.lowerBound), severityRange.upperBound)
    }

    /// « Légère », « Modérée », « Marquée » ou « Sévère ».
    public static func severityLabel(_ severity: Double) -> String {
        switch clampedSeverity(severity) {
        case ..<0.25: return "Légère"
        case ..<0.55: return "Modérée"
        case ..<0.8: return "Marquée"
        default: return "Sévère"
        }
    }
}

/// Type de daltonisme (dichromatie).
public enum ColorDeficiency: Equatable, Sendable {
    case protanopia, deuteranopia, tritanopia
}

/// Paramètres de rendu d'un défaut visuel. Les longueurs sont des **fractions du côté court** de l'image,
/// pour que l'effet ne dépende pas de la résolution.
public struct ConditionRendering: Equatable, Sendable {
    /// σ du flou gaussien (fraction du côté court).
    public var blurFraction: Double = 0
    /// Longueur du flou directionnel (astigmatisme) et sa direction.
    public var directionalBlurFraction: Double = 0
    public var directionalBlurAngleDegrees: Double = 0
    public var colorDeficiency: ColorDeficiency?
    /// 0 = vision normale des couleurs, 1 = dichromatie complète.
    public var colorDeficiencySeverity: Double = 0
    /// 1 = contraste normal.
    public var contrast: Double = 1
    /// 0 = aucun jaunissement.
    public var yellowing: Double = 0
    /// Voile blanc ajouté (éblouissement diffus), 0 = aucun.
    public var haze: Double = 0
    /// Rayon de la tache centrale (DMLA), fraction du côté court ; 0 = aucune.
    public var centralScotomaRadiusFraction: Double = 0
    /// Rayon du champ conservé (glaucome), fraction du côté court ; nil = champ complet.
    public var tunnelRadiusFraction: Double?

    public init() {}
}
