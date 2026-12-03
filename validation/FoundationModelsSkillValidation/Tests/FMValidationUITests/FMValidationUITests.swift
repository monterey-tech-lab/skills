import Testing
@testable import FMValidationUI

@MainActor
struct FMValidationUITests {
    @Test
    func streamAndPlannerModelsConstruct() {
        let stream = StreamModel()
        let planner = PlannerModel()
        #expect(stream.snapshot == nil)
        #expect(planner.output.isEmpty)
    }
}
