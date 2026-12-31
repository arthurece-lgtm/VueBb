import Foundation

/// Étape de développement décrite par les sources (une fiche affichée dans l'app).
///
/// Le texte de `lines` reformule UNIQUEMENT ce que disent les pages de référence
/// (voir README § « Source de référence et synthèse fidèle »). Ne rien ajouter qui n'y figure pas.
public struct AgeStage: Equatable, Identifiable, Sendable {
    public let id: String
    public let title: String
    /// Premier âge (en mois) couvert par l'étape.
    public let startMonths: Double
    public let lines: [String]
    /// Précise les mois pour lesquels les sources ne disent rien de spécifique.
    public let note: String?

    public init(id: String, title: String, startMonths: Double, lines: [String], note: String? = nil) {
        self.id = id
        self.title = title
        self.startMonths = startMonths
        self.lines = lines
        self.note = note
    }
}

public enum AgeStages {
    public static let all: [AgeStage] = [
        AgeStage(
            id: "naissance",
            title: "Naissance",
            startMonths: 0,
            lines: [
                "Acuité très limitée : environ 1/30e de celle d'un adulte.",
                "Vision très floue, mais contrastes et mouvements sont distingués dès les premiers jours.",
                "Cônes et bâtonnets pas pleinement fonctionnels : palette de couleurs limitée, perception en nuances de gris.",
                "Besoin d'environ 50 fois plus de lumière qu'un adulte ; se tourne vers les sources lumineuses.",
                "Dès 2–3 jours, perçoit visages et expressions à environ 20 cm ; au-delà de 60 cm, tout est flou.",
                "Attiré par les visages humains, notamment celui de sa mère."
            ]
        ),
        AgeStage(
            id: "1-2-mois",
            title: "1 à 2 mois",
            startMonths: 1,
            lines: [
                "1 mois : commence à percevoir le rouge et le vert, mais seulement de près ; les détails restent indistincts.",
                "Commence à distinguer les formes et les couleurs.",
                "Le suivi des objets en mouvement s'améliore considérablement.",
                "Fixe intensément le visage de ses parents.",
                "2 mois : voit à 60 cm, avec un angle de 30°, et distingue mieux son environnement.",
                "À partir de 2–3 mois : distingue les couleurs primaires (rouge, bleu, vert)."
            ]
        ),
        AgeStage(
            id: "3-mois",
            title: "3 mois",
            startMonths: 3,
            lines: [
                "La perception lumineuse s'améliore ; distingue précisément les couleurs proches (bleu et vert) et les détails des objets proches.",
                "Reconnaissance des visages plus précise : différencie sa mère d'un étranger.",
                "Perçoit les couleurs et suit les objets en mouvement."
            ]
        ),
        AgeStage(
            id: "4-5-mois",
            title: "4 à 5 mois",
            startMonths: 4,
            lines: [
                "4 mois : commence à percevoir le jaune ; le champ de vision s'élargit lorsqu'il relève la tête.",
                "La vision s'affine ; différencie les couleurs primaires plus précisément.",
                "Suit les objets en mouvement rapide.",
                "Commence à coordonner sa vision avec les mouvements de sa main.",
                "5 mois : voit sur les côtés ; vision binoculaire, donc perception du relief ; perçoit les couleurs intermédiaires (beige, rose)."
            ]
        ),
        AgeStage(
            id: "6-9-mois",
            title: "6 à 9 mois",
            startMonths: 6,
            lines: [
                "Le champ de vision atteint 60° et il évalue de mieux en mieux les distances.",
                "La vision devient plus nette et la perception de la profondeur s'améliore.",
                "La plupart des bébés perçoivent toutes les couleurs de base."
            ],
            note: "7 à 9 mois : pas de description propre dans les sources (valeurs interpolées)."
        ),
        AgeStage(
            id: "10-12-mois",
            title: "10 à 12 mois",
            startMonths: 10,
            lines: [
                "À 1 an, vision proche de celle d'un adulte : nette, toutes les couleurs et leurs nuances, relief perçu avec précision.",
                "Identifie avec précision formes, couleurs et visages familiers.",
                "Mémoire visuelle : se souvient d'objets ou de personnes hors de son champ de vision."
            ]
        ),
        AgeStage(
            id: "apres-12-mois",
            title: "Après 12 mois",
            startMonths: 12.5,
            lines: [],
            note: "La source s'arrête à 12 mois. Jusqu'à 36 mois, la netteté et les couleurs restent au niveau de 12 mois : aucune évolution supplémentaire n'est simulée."
        )
    ]

    /// Étape correspondant à l'âge (la dernière dont `startMonths` ≤ âge).
    public static func stage(forAgeMonths ageMonths: Double) -> AgeStage {
        let age = BabyVisionModel.clampedAge(ageMonths)
        return all.last(where: { $0.startMonths <= age }) ?? all[0]
    }
}
