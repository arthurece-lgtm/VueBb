import Foundation

/// Étape de développement décrite par la source (une fiche affichée dans l'app).
///
/// Le texte de `lines` reformule UNIQUEMENT ce que dit la page de référence
/// (voir README § « Synthèse fidèle de la source »). Ne rien ajouter qui n'y figure pas.
public struct AgeStage: Equatable, Identifiable {
    public let id: String
    public let title: String
    /// Premier âge (en mois) couvert par l'étape.
    public let startMonths: Double
    public let lines: [String]
    /// Précise les mois pour lesquels la source ne dit rien de spécifique.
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
                "Vision floue, mais contrastes et mouvements sont distingués dès les premiers jours.",
                "Cônes et bâtonnets présents mais pas pleinement fonctionnels : palette de couleurs limitée (pas de vision en noir et blanc).",
                "Attiré par les visages humains, notamment celui de sa mère."
            ]
        ),
        AgeStage(
            id: "1-2-mois",
            title: "1 à 2 mois",
            startMonths: 1,
            lines: [
                "Commence à distinguer les formes et les couleurs.",
                "Le suivi des objets en mouvement s'améliore considérablement.",
                "Fixe intensément le visage de ses parents.",
                "À partir de 2–3 mois : distingue les couleurs primaires (rouge, bleu, vert)."
            ]
        ),
        AgeStage(
            id: "3-mois",
            title: "3 mois",
            startMonths: 3,
            lines: [
                "Reconnaissance des visages plus précise : différencie sa mère d'un étranger.",
                "Perçoit les couleurs et suit les objets en mouvement."
            ]
        ),
        AgeStage(
            id: "4-5-mois",
            title: "4 à 5 mois",
            startMonths: 4,
            lines: [
                "La vision s'affine ; différencie les couleurs primaires plus précisément.",
                "Suit les objets en mouvement rapide.",
                "Commence à coordonner sa vision avec les mouvements de sa main."
            ],
            note: "5 mois : pas de description propre dans la source (valeurs interpolées)."
        ),
        AgeStage(
            id: "6-9-mois",
            title: "6 à 9 mois",
            startMonths: 6,
            lines: [
                "La vision devient plus nette et la perception de la profondeur s'améliore.",
                "La plupart des bébés perçoivent toutes les couleurs de base."
            ],
            note: "7 à 9 mois : pas de description propre dans la source (valeurs interpolées)."
        ),
        AgeStage(
            id: "10-12-mois",
            title: "10 à 12 mois",
            startMonths: 10,
            lines: [
                "Capacité visuelle proche de celle d'un adulte.",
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
