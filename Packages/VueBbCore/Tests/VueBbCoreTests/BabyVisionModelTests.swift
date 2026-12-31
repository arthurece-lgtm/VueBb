import XCTest
@testable import VueBbCore

final class BabyVisionModelTests: XCTestCase {

    // MARK: - Acuité

    func testBirthAcuityIsOneThirtiethOfAdult() {
        // Source : « environ 1/30e de celle d'un adulte ».
        XCTAssertEqual(BabyVisionModel.acuity(ageMonths: 0), 1.0 / 30.0, accuracy: 1e-12)
        XCTAssertEqual(BabyVisionModel.parameters(ageMonths: 0).snellenLabel, "20/600")
        XCTAssertEqual(BabyVisionModel.parameters(ageMonths: 0).acuityPercentLabel, "3 %")
    }

    func testAcuityAtTwelveMonthsIsAdultLike() {
        XCTAssertEqual(BabyVisionModel.acuity(ageMonths: 12), 1.0, accuracy: 1e-12)
        XCTAssertEqual(BabyVisionModel.parameters(ageMonths: 12).snellenLabel, "20/20")
        XCTAssertEqual(BabyVisionModel.parameters(ageMonths: 12).acuityPercentLabel, "100 %")
    }

    func testAcuityIsGeometricInterpolation() {
        // 30^(6/12 - 1) = 30^-0.5
        XCTAssertEqual(BabyVisionModel.acuity(ageMonths: 6), 0.18257418583505536, accuracy: 1e-9)
    }

    func testAcuityAndSaturationAreMonotonic() {
        var previousAcuity = -Double.infinity
        var previousSaturation = -Double.infinity
        for age in stride(from: 0.0, through: 12.0, by: 0.25) {
            let acuity = BabyVisionModel.acuity(ageMonths: age)
            let saturation = BabyVisionModel.saturation(ageMonths: age)
            XCTAssertGreaterThan(acuity, previousAcuity, "acuité non croissante à \(age) mois")
            XCTAssertGreaterThanOrEqual(saturation, previousSaturation, "saturation décroissante à \(age) mois")
            previousAcuity = acuity
            previousSaturation = saturation
        }
    }

    func testAgeIsClamped() {
        XCTAssertEqual(BabyVisionModel.acuity(ageMonths: -5), BabyVisionModel.acuity(ageMonths: 0))
        XCTAssertEqual(BabyVisionModel.acuity(ageMonths: 99), BabyVisionModel.acuity(ageMonths: 12))
        XCTAssertEqual(BabyVisionModel.saturation(ageMonths: -5), BabyVisionModel.saturation(ageMonths: 0))
        XCTAssertEqual(BabyVisionModel.saturation(ageMonths: 99), BabyVisionModel.saturation(ageMonths: 12))
    }

    // MARK: - Saturation

    func testSaturationKeyframesAndInterpolation() {
        XCTAssertEqual(BabyVisionModel.saturation(ageMonths: 0), 0.10, accuracy: 1e-12)
        XCTAssertEqual(BabyVisionModel.saturation(ageMonths: 3), 0.55, accuracy: 1e-12)
        XCTAssertEqual(BabyVisionModel.saturation(ageMonths: 6), 0.92, accuracy: 1e-12)
        XCTAssertEqual(BabyVisionModel.saturation(ageMonths: 12), 1.00, accuracy: 1e-12)
        XCTAssertEqual(BabyVisionModel.saturation(ageMonths: 0.5), 0.15, accuracy: 1e-12)
        XCTAssertEqual(BabyVisionModel.saturation(ageMonths: 5), 0.85, accuracy: 1e-12)
        XCTAssertEqual(BabyVisionModel.saturation(ageMonths: 9), 0.96, accuracy: 1e-12)
    }

    func testNewbornIsNeverBlackAndWhite() {
        // Source : « les nouveau-nés ne naissent pas avec une vision en noir et blanc ».
        XCTAssertGreaterThan(BabyVisionModel.saturation(ageMonths: 0), 0)
    }

    // MARK: - Flou

    func testBlurSigmaDegreesAtBirth() {
        let parameters = BabyVisionModel.parameters(ageMonths: 0)
        XCTAssertEqual(parameters.blurSigmaDegrees, BabyVisionModel.contrastAttenuationFactor, accuracy: 1e-9)
        XCTAssertEqual(BabyVisionModel.contrastAttenuationFactor, 0.34154, accuracy: 1e-4)
    }

    func testBlurSigmaPixelsScalesWithGeometryAndIntensity() {
        let parameters = BabyVisionModel.parameters(ageMonths: 0)
        let pixelsPerDegree = BabyVisionModel.pixelsPerDegree(imageShortSidePixels: 720, shortSideFieldOfViewDegrees: 38)
        XCTAssertEqual(pixelsPerDegree, 720.0 / 38.0, accuracy: 1e-12)

        let x1 = BabyVisionModel.blurSigmaPixels(parameters: parameters, pixelsPerDegree: pixelsPerDegree, intensity: 1)
        let x3 = BabyVisionModel.blurSigmaPixels(parameters: parameters, pixelsPerDegree: pixelsPerDegree, intensity: 3)
        let extra = parameters.blurSigmaDegrees - BabyVisionModel.adultBlurSigmaDegrees
        XCTAssertEqual(x1, extra * pixelsPerDegree, accuracy: 1e-9)
        XCTAssertEqual(x3, 3 * x1, accuracy: 1e-9)
        // Ordre de grandeur de référence (prototype Python) : ≈ 6,3 px à ×1 (flou adulte retranché).
        XCTAssertEqual(x1, 6.26, accuracy: 0.05)
    }

    func testNoExtraBlurAtTwelveMonths() {
        let parameters = BabyVisionModel.parameters(ageMonths: 12)
        let sigma = BabyVisionModel.blurSigmaPixels(parameters: parameters, pixelsPerDegree: 20, intensity: 5)
        XCTAssertEqual(sigma, 0, accuracy: 1e-9)
    }

    func testBlurSigmaPixelsClampsIntensity() {
        let parameters = BabyVisionModel.parameters(ageMonths: 0)
        let low = BabyVisionModel.blurSigmaPixels(parameters: parameters, pixelsPerDegree: 10, intensity: -3)
        let high = BabyVisionModel.blurSigmaPixels(parameters: parameters, pixelsPerDegree: 10, intensity: 99)
        let extra = parameters.blurSigmaDegrees - BabyVisionModel.adultBlurSigmaDegrees
        XCTAssertEqual(low, extra * 10 * BabyVisionModel.intensityRange.lowerBound, accuracy: 1e-9)
        XCTAssertEqual(high, extra * 10 * BabyVisionModel.intensityRange.upperBound, accuracy: 1e-9)
    }

    func testBlurDecreasesWithAge() {
        var previous = Double.infinity
        for age in stride(from: 0.0, through: 12.0, by: 1.0) {
            let sigma = BabyVisionModel.parameters(ageMonths: age).blurSigmaDegrees
            XCTAssertLessThan(sigma, previous)
            previous = sigma
        }
    }

    // MARK: - Champ de vision

    func testShortSideFieldOfView() {
        XCTAssertEqual(
            BabyVisionModel.shortSideFieldOfViewDegrees(longSideFieldOfViewDegrees: 60, shortToLongRatio: 1),
            60, accuracy: 1e-9)
        // iPhone grand-angle 63° en 16:9 → ≈ 38° sur le côté court.
        XCTAssertEqual(
            BabyVisionModel.shortSideFieldOfViewDegrees(longSideFieldOfViewDegrees: 63, shortToLongRatio: 720.0 / 1280.0),
            38.04, accuracy: 0.05)
    }

    // MARK: - Libellés

    func testAgeLabel() {
        XCTAssertEqual(BabyVisionModel.ageLabel(ageMonths: 0), "Naissance")
        XCTAssertEqual(BabyVisionModel.ageLabel(ageMonths: 0.2), "Naissance")
        XCTAssertEqual(BabyVisionModel.ageLabel(ageMonths: -1), "Naissance")
        XCTAssertEqual(BabyVisionModel.ageLabel(ageMonths: 0.5), "0,5 mois")
        XCTAssertEqual(BabyVisionModel.ageLabel(ageMonths: 1), "1 mois")
        XCTAssertEqual(BabyVisionModel.ageLabel(ageMonths: 3.5), "3,5 mois")
        XCTAssertEqual(BabyVisionModel.ageLabel(ageMonths: 3.74), "3,5 mois")
        XCTAssertEqual(BabyVisionModel.ageLabel(ageMonths: 3.76), "4 mois")
        XCTAssertEqual(BabyVisionModel.ageLabel(ageMonths: 12), "12 mois")
        XCTAssertEqual(BabyVisionModel.ageLabel(ageMonths: 20), "12 mois")
    }

    // MARK: - Étapes

    func testStageLookup() {
        XCTAssertEqual(AgeStages.stage(forAgeMonths: -1).id, "naissance")
        XCTAssertEqual(AgeStages.stage(forAgeMonths: 0).id, "naissance")
        XCTAssertEqual(AgeStages.stage(forAgeMonths: 0.99).id, "naissance")
        XCTAssertEqual(AgeStages.stage(forAgeMonths: 1).id, "1-2-mois")
        XCTAssertEqual(AgeStages.stage(forAgeMonths: 2.5).id, "1-2-mois")
        XCTAssertEqual(AgeStages.stage(forAgeMonths: 3).id, "3-mois")
        XCTAssertEqual(AgeStages.stage(forAgeMonths: 4).id, "4-5-mois")
        XCTAssertEqual(AgeStages.stage(forAgeMonths: 5.5).id, "4-5-mois")
        XCTAssertEqual(AgeStages.stage(forAgeMonths: 6).id, "6-9-mois")
        XCTAssertEqual(AgeStages.stage(forAgeMonths: 9.5).id, "6-9-mois")
        XCTAssertEqual(AgeStages.stage(forAgeMonths: 10).id, "10-12-mois")
        XCTAssertEqual(AgeStages.stage(forAgeMonths: 12).id, "10-12-mois")
        XCTAssertEqual(AgeStages.stage(forAgeMonths: 50).id, "10-12-mois")
    }

    func testStagesAreOrderedAndUnique() {
        let starts = AgeStages.all.map(\.startMonths)
        XCTAssertEqual(starts, starts.sorted())
        XCTAssertEqual(Set(AgeStages.all.map(\.id)).count, AgeStages.all.count)
        XCTAssertEqual(starts.first, 0)
        XCTAssertTrue(AgeStages.all.allSatisfy { !$0.lines.isEmpty })
    }
}
