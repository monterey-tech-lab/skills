import FoundationModels
import Testing
@testable import FMValidationCore

struct FMValidationCoreTests {
    @Test
    func makeSessionDefaultsToOnDeviceWithoutEntitlement() {
        let choice = makeSession(preferCloud: true, hasPCCEntitlement: false)
        guard case .onDevice = choice else {
            Issue.record("Expected on-device session when PCC entitlement is missing")
            return
        }
    }

    @Test
    func poiToolIsConstructible() {
        let session = makePOISession()
        #expect(session.isResponding == false)
    }
}
