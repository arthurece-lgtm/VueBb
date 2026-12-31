import Testing
@testable import VueBbCore

@Suite("BabyVisionModel Tests")
struct BabyVisionModelTests {

    // MARK: - Acuité

    @Test("Acuité à la naissance = 1/30e de celle d'un adulte")
    func birthAcuityIsOneThirtiethOfAdult() {
        // Source : « environ 1/30e de celle d'un adulte ».
        #expect(BabyVisionModel.acuity(ageMonths: 0) == 1.0 / 30.0)
        #expect(BabyVisionModel.parameters(ageMonths: 0).snellenLabel == "20/600")
        #expect(BabyVisionModel.parameters(ageMonths: 0).acuityPercentLabel == "3 %")
    }

    @Test("Acuité à 12 mois proche de l'adulte")
    func acuityAtTwelveMonthsIsAdultLike() {
        #expect(BabyVisionModel.acuity(ageMonths: 12) == 1.0)
        #expect(BabyVisionModel.parameters(ageMonths: 12).snellenLabel == "20/20")
        #expect(BabyVisionModel.parameters(ageMonths: 12).acuityPercentLabel == "100 %")
    }

    @Test("Acuité = interpolation géométrique")
    func acuityIsGeometricInterpolation() {
        // 30^(6/12 - 1) = 30^-0.5
        #expect(abs(BabyVisionModel.acuity(ageMonths: 6) - 0.18257418583505536) < 1e-9)
    }

    @Test("Acuité et saturation croissantes jusqu'à 12 mois, puis constantes")
    func acuityAndSaturationEvolveThroughTwelveMonthsThenRemainConstant() {
        var previousAcuity = -Double.infinity
        var previousSaturation = -Double.infinity
        for age in stride(from: 0.0, through: 36.0, by: 0.25) {
            let acuity = BabyVisionModel.acuity(ageMonths: age)
            let saturation = BabyVisionModel.saturation(ageMonths: age)
            if age <= BabyVisionModel.sourceMaxAgeMonths {
                #expect(acuity > previousAcuity, "acuité non croissante à \(age) mois")
                #expect(saturation >= previousSaturation, "saturation décroissante à \(age) mois")
            } else {
                #expect(abs(acuity - previousAcuity) < 1e-12, "acuité modifiée après 12 mois (\(age))")
                #expect(abs(saturation - previousSaturation) < 1e-12, "saturation modifiée après 12 mois (\(age))")
            }
            previousAcuity = acuity
            previousSaturation = saturation
        }
    }

    @Test("Âge borné entre 0 et 36 mois")
    func ageIsClamped() {
        #expect(BabyVisionModel.acuity(ageMonths: -5) == BabyVisionModel.acuity(ageMonths: 0))
        #expect(BabyVisionModel.acuity(ageMonths: 99) == BabyVisionModel.acuity(ageMonths: 36))
        #expect(BabyVisionModel.saturation(ageMonths: -5) == BabyVisionModel.saturation(ageMonths: 0))
        #expect(BabyVisionModel.saturation(ageMonths: 99) == BabyVisionModel.saturation(ageMonths: 36))
        #expect(BabyVisionModel.parameters(ageMonths: -5).ageMonths == 0)
        #expect(BabyVisionModel.parameters(ageMonths: 99).ageMonths == 36)
    }

    @Test("Les paramètres restent au niveau de 12 mois jusqu'à 3 ans")
    func parametersStayAtTwelveMonthLevelThroughThreeYears() {
        let atTwelveMonths = BabyVisionModel.parameters(ageMonths: 12)
        for age in [12.0, 18.0, 24.0, 36.0] {
            let parameters = BabyVisionModel.parameters(ageMonths: age)
            #expect(parameters.ageMonths == age)
            #expect(abs(parameters.acuity - atTwelveMonths.acuity) < 1e-12)
            #expect(abs(parameters.saturation - atTwelveMonths.saturation) < 1e-12)
            #expect(parameters.snellenLabel == "20/20")
        }
    }

    // MARK: - Saturation

    @Test("Points de contrôle et interpolation de la saturation")
    func saturationKeyframesAndInterpolation() {
        #expect(abs(BabyVisionModel.saturation(ageMonths: 0) - 0.10) < 1e-12)
        #expect(abs(BabyVisionModel.saturation(ageMonths: 3) - 0.55) < 1e-12)
        #expect(abs(BabyVisionModel.saturation(ageMonths: 6) - 0.92) < 1e-12)
        #expect(abs(BabyVisionModel.saturation(ageMonths: 12) - 1.00) < 1e-12)
        #expect(abs(BabyVisionModel.saturation(ageMonths: 24) - 1.00) < 1e-12)
        #expect(abs(BabyVisionModel.saturation(ageMonths: 36) - 1.00) < 1e-12)
        #expect(abs(BabyVisionModel.saturation(ageMonths: 0.5) - 0.15) < 1e-12)
        #expect(abs(BabyVisionModel.saturation(ageMonths: 5) - 0.85) < 1e-12)
        #expect(abs(BabyVisionModel.saturation(ageMonths: 9) - 0.96) < 1e-12)
    }

    @Test("Le nouveau-né ne voit pas en noir et blanc")
    func newbornIsNeverBlackAndWhite() {
        // Source : « les nouveau-nés ne naissent pas avec une vision en noir et blanc ».
        #expect(BabyVisionModel.saturation(ageMonths: 0) > 0)
    }

    // MARK: - Flou

    @Test("σ du flou à la naissance")
    func blurSigmaDegreesAtBirth() {
        let parameters = BabyVisionModel.parameters(ageMonths: 0)
        #expect(abs(parameters.blurSigmaDegrees - BabyVisionModel.contrastAttenuationFactor) < 1e-9)
        #expect(abs(BabyVisionModel.contrastAttenuationFactor - 0.34154) < 1e-4)
    }

    @Test("σ du flou proportionnel à la géométrie et à l'intensité")
    func blurSigmaPixelsScalesWithGeometryAndIntensity() {
        let parameters = BabyVisionModel.parameters(ageMonths: 0)
        let pixelsPerDegree = BabyVisionModel.pixelsPerDegree(imageShortSidePixels: 720, shortSideFieldOfViewDegrees: 38)
        #expect(abs(pixelsPerDegree - 720.0 / 38.0) < 1e-12)

        let x1 = BabyVisionModel.blurSigmaPixels(parameters: parameters, pixelsPerDegree: pixelsPerDegree, intensity: 1)
        let x3 = BabyVisionModel.blurSigmaPixels(parameters: parameters, pixelsPerDegree: pixelsPerDegree, intensity: 3)
        let extra = parameters.blurSigmaDegrees - BabyVisionModel.adultBlurSigmaDegrees
        #expect(abs(x1 - extra * pixelsPerDegree) < 1e-9)
        #expect(abs(x3 - 3 * x1) < 1e-9)
        // Ordre de grandeur de référence (prototype Python) : ≈ 6,3 px à ×1 (flou adulte retranché).
        #expect(abs(x1 - 6.26) < 0.05)
    }

    @Test("Pas de flou supplémentaire à partir de 12 mois")
    func noExtraBlurFromTwelveMonths() {
        for age in [12.0, 24.0, 36.0] {
            let parameters = BabyVisionModel.parameters(ageMonths: age)
            let sigma = BabyVisionModel.blurSigmaPixels(parameters: parameters, pixelsPerDegree: 20, intensity: 5)
            #expect(abs(sigma) < 1e-9, "flou résiduel à \(age) mois")
        }
    }

    @Test("Le flou reste constant après 12 mois")
    func blurRemainsConstantAfterTwelveMonths() {
        let atTwelveMonths = BabyVisionModel.parameters(ageMonths: 12).blurSigmaDegrees
        for age in [12.5, 18.0, 24.0, 36.0] {
            #expect(abs(BabyVisionModel.parameters(ageMonths: age).blurSigmaDegrees - atTwelveMonths) < 1e-12)
        }
    }

    @Test("Intensité du flou bornée")
    func blurSigmaPixelsClampsIntensity() {
        let parameters = BabyVisionModel.parameters(ageMonths: 0)
        let low = BabyVisionModel.blurSigmaPixels(parameters: parameters, pixelsPerDegree: 10, intensity: -3)
        let high = BabyVisionModel.blurSigmaPixels(parameters: parameters, pixelsPerDegree: 10, intensity: 99)
        let extra = parameters.blurSigmaDegrees - BabyVisionModel.adultBlurSigmaDegrees
        #expect(abs(low - extra * 10 * BabyVisionModel.intensityRange.lowerBound) < 1e-9)
        #expect(abs(high - extra * 10 * BabyVisionModel.intensityRange.upperBound) < 1e-9)
    }

    @Test("Le flou diminue avec l'âge")
    func blurDecreasesWithAge() {
        var previous = Double.infinity
        for age in stride(from: 0.0, through: 12.0, by: 1.0) {
            let sigma = BabyVisionModel.parameters(ageMonths: age).blurSigmaDegrees
            #expect(sigma < previous)
            previous = sigma
        }
    }

    // MARK: - Champ de vision

    @Test("Champ de vision du côté court")
    func shortSideFieldOfView() {
        #expect(abs(
            BabyVisionModel.shortSideFieldOfViewDegrees(longSideFieldOfViewDegrees: 60, shortToLongRatio: 1) - 60
        ) < 1e-9)
        // iPhone grand-angle 63° en 16:9 → ≈ 38° sur le côté court.
        #expect(abs(
            BabyVisionModel.shortSideFieldOfViewDegrees(longSideFieldOfViewDegrees: 63, shortToLongRatio: 720.0 / 1280.0) - 38.04
        ) < 0.05)
    }

    // MARK: - Libellés

    @Test("Libellé d'âge")
    func ageLabel() {
        #expect(BabyVisionModel.ageLabel(ageMonths: 0) == "Naissance")
        #expect(BabyVisionModel.ageLabel(ageMonths: 0.2) == "Naissance")
        #expect(BabyVisionModel.ageLabel(ageMonths: -1) == "Naissance")
        #expect(BabyVisionModel.ageLabel(ageMonths: 0.5) == "0,5 mois")
        #expect(BabyVisionModel.ageLabel(ageMonths: 1) == "1 mois")
        #expect(BabyVisionModel.ageLabel(ageMonths: 3.5) == "3,5 mois")
        #expect(BabyVisionModel.ageLabel(ageMonths: 3.74) == "3,5 mois")
        #expect(BabyVisionModel.ageLabel(ageMonths: 3.76) == "4 mois")
        #expect(BabyVisionModel.ageLabel(ageMonths: 12) == "1 an")
        #expect(BabyVisionModel.ageLabel(ageMonths: 18) == "1 an et 6 mois")
        #expect(BabyVisionModel.ageLabel(ageMonths: 20) == "1 an et 8 mois")
        #expect(BabyVisionModel.ageLabel(ageMonths: 24) == "2 ans")
        #expect(BabyVisionModel.ageLabel(ageMonths: 30) == "2 ans et 6 mois")
        #expect(BabyVisionModel.ageLabel(ageMonths: 36) == "3 ans")
        #expect(BabyVisionModel.ageLabel(ageMonths: 99) == "3 ans")
    }

    // MARK: - Étapes

    @Test("Recherche d'étape par âge")
    func stageLookup() {
        #expect(AgeStages.stage(forAgeMonths: -1).id == "naissance")
        #expect(AgeStages.stage(forAgeMonths: 0).id == "naissance")
        #expect(AgeStages.stage(forAgeMonths: 0.99).id == "naissance")
        #expect(AgeStages.stage(forAgeMonths: 1).id == "1-2-mois")
        #expect(AgeStages.stage(forAgeMonths: 2.5).id == "1-2-mois")
        #expect(AgeStages.stage(forAgeMonths: 3).id == "3-mois")
        #expect(AgeStages.stage(forAgeMonths: 4).id == "4-5-mois")
        #expect(AgeStages.stage(forAgeMonths: 5.5).id == "4-5-mois")
        #expect(AgeStages.stage(forAgeMonths: 6).id == "6-9-mois")
        #expect(AgeStages.stage(forAgeMonths: 9.5).id == "6-9-mois")
        #expect(AgeStages.stage(forAgeMonths: 10).id == "10-12-mois")
        #expect(AgeStages.stage(forAgeMonths: 12).id == "10-12-mois")
        #expect(AgeStages.stage(forAgeMonths: 12.5).id == "apres-12-mois")
        #expect(AgeStages.stage(forAgeMonths: 24).id == "apres-12-mois")
        #expect(AgeStages.stage(forAgeMonths: 36).id == "apres-12-mois")
        #expect(AgeStages.stage(forAgeMonths: 50).id == "apres-12-mois")
    }

    @Test("Étapes ordonnées et uniques")
    func stagesAreOrderedAndUnique() {
        let starts = AgeStages.all.map(\.startMonths)
        #expect(starts == starts.sorted())
        #expect(Set(AgeStages.all.map(\.id)).count == AgeStages.all.count)
        #expect(starts.first == 0)
        #expect(AgeStages.all.allSatisfy { !$0.lines.isEmpty || $0.note != nil })
        #expect(AgeStages.all.last?.startMonths == 12.5)
        #expect(AgeStages.all.last?.lines.isEmpty == true)
        #expect(AgeStages.all.last?.note != nil)
    }
}
