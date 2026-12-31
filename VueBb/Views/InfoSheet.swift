import SwiftUI

/// Fiche « À propos » : méthode, source, limites et confidentialité.
struct InfoSheet: View {
    @Environment(\.dismiss) private var dismiss

    private let sourceURL = URL(string: "https://opticalairlines.com/blogs/news/la-vision-des-nouveau-nes-un-voyage-fascinant-de-la-naissance-a-12-mois")
    private let secondSourceURL = URL(string: "https://www.parclaservision.fr/comment-voit-bebe/")

    var body: some View {
        NavigationStack {
            List {
                Section("Comment ça marche") {
                    Text("Vue de Bébé simule, de façon illustrative, ce qu'un bébé perçoit de la naissance à 3 ans. Deux effets évoluent avec l'âge jusqu'à 12 mois : la netteté (flou) et l'intensité des couleurs. Au-delà, ils restent constants jusqu'à 36 mois.")
                    Text("La force du flou est multipliée par 3 par rapport à l'angle de champ réel de la caméra, pour compenser le fait que l'écran est regardé de plus loin et occupe un angle plus petit.")
                }

                Section("Source") {
                    Text("Les repères (acuité à la naissance d'environ 1/30e de celle d'un adulte, couleurs primaires dès 2–3 mois, vision plus nette vers 6 mois, proche de l'adulte à 10–12 mois…) viennent de deux articles grand public (Optical Airlines et Parc Laser Vision). Les valeurs entre deux repères sont interpolées.")
                    Text("Les sources s'arrêtent à 12 mois. Entre 12 et 36 mois, le maintien des effets est un choix d'interface illustratif, pas une progression mesurée.")
                    if let sourceURL {
                        Link("Article d'Optical Airlines", destination: sourceURL)
                    }
                    if let secondSourceURL {
                        Link("Article du Parc Laser Vision", destination: secondSourceURL)
                    }
                }

                Section("Limites") {
                    Text("Ce n'est pas un outil médical et il ne remplace pas un examen ophtalmologique. En cas de doute sur la vue d'un enfant, consultez un professionnel de santé.")
                }

                Section("Confidentialité") {
                    Text("Les images de la caméra sont traitées sur l'appareil. Elles ne sont ni enregistrées ni envoyées.")
                }
            }
            .navigationTitle("À propos")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fermer") { dismiss() }
                }
            }
        }
    }
}
