import Testing
@testable import VueBbCore

@Suite("VisionCondition Tests")
struct VisionConditionTests {

    @Test("Sévérité zéro = aucun effet", arguments: VisionCondition.allCases)
    func zeroSeverityHasNoEffect(condition: VisionCondition) {
        let r = condition.rendering(severity: 0)
        #expect(r.blurFraction == 0)
        #expect(r.directionalBlurFraction == 0)
        #expect(r.colorDeficiencySeverity == 0)
        #expect(r.contrast == 1)
    }

    @Test("Sévérité bornée entre 0 et 1")
    func severityIsClamped() {
        #expect(VisionCondition.myopia.rendering(severity: 5) == VisionCondition.myopia.rendering(severity: 1))
        #expect(VisionCondition.myopia.rendering(severity: -1) == VisionCondition.myopia.rendering(severity: 0))
    }

    @Test("Flou de myopie croissant avec la sévérité")
    func myopiaBlurGrowsWithSeverity() {
        let low = VisionCondition.myopia.rendering(severity: 0.2).blurFraction
        let high = VisionCondition.myopia.rendering(severity: 0.9).blurFraction
        #expect(high > low)
    }

    @Test("Tunnel du glaucome rétrécit avec la sévérité")
    func glaucomaTunnelShrinksWithSeverity() throws {
        let mild = try #require(VisionCondition.glaucoma.rendering(severity: 0.1).tunnelRadiusFraction)
        let severe = try #require(VisionCondition.glaucoma.rendering(severity: 1).tunnelRadiusFraction)
        #expect(severe < mild)
    }

    @Test("Types de daltonisme")
    func colorDeficiencyKinds() {
        #expect(VisionCondition.protanopia.rendering(severity: 1).colorDeficiency == .protanopia)
        #expect(VisionCondition.deuteranopia.rendering(severity: 1).colorDeficiency == .deuteranopia)
        #expect(VisionCondition.tritanopia.rendering(severity: 1).colorDeficiency == .tritanopia)
    }
}
