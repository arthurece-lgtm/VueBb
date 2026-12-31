import XCTest
@testable import VueBbCore

final class VisionConditionTests: XCTestCase {

    func testZeroSeverityHasNoEffect() {
        for condition in VisionCondition.allCases {
            let r = condition.rendering(severity: 0)
            XCTAssertEqual(r.blurFraction, 0, accuracy: 1e-12, condition.title)
            XCTAssertEqual(r.directionalBlurFraction, 0, accuracy: 1e-12, condition.title)
            XCTAssertEqual(r.colorDeficiencySeverity, 0, accuracy: 1e-12, condition.title)
            XCTAssertEqual(r.contrast, 1, accuracy: 1e-12, condition.title)
        }
    }

    func testSeverityIsClamped() {
        XCTAssertEqual(VisionCondition.myopia.rendering(severity: 5), VisionCondition.myopia.rendering(severity: 1))
        XCTAssertEqual(VisionCondition.myopia.rendering(severity: -1), VisionCondition.myopia.rendering(severity: 0))
    }

    func testMyopiaBlurGrowsWithSeverity() {
        let low = VisionCondition.myopia.rendering(severity: 0.2).blurFraction
        let high = VisionCondition.myopia.rendering(severity: 0.9).blurFraction
        XCTAssertGreaterThan(high, low)
    }

    func testGlaucomaTunnelShrinksWithSeverity() throws {
        let mild = try XCTUnwrap(VisionCondition.glaucoma.rendering(severity: 0.1).tunnelRadiusFraction)
        let severe = try XCTUnwrap(VisionCondition.glaucoma.rendering(severity: 1).tunnelRadiusFraction)
        XCTAssertLessThan(severe, mild)
    }

    func testColorDeficiencyKinds() {
        XCTAssertEqual(VisionCondition.protanopia.rendering(severity: 1).colorDeficiency, .protanopia)
        XCTAssertEqual(VisionCondition.deuteranopia.rendering(severity: 1).colorDeficiency, .deuteranopia)
        XCTAssertEqual(VisionCondition.tritanopia.rendering(severity: 1).colorDeficiency, .tritanopia)
    }
}
