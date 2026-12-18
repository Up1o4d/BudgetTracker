@testable import BudgetTracker
import Foundation
import struct SwiftUI.Binding
import Testing

struct AppRouterTests {
    let sut = AppRouter()

    /// Records which callbacks a request fired.
    final class CallbackLog {
        var confirmCount = 0
        var cancelCount = 0
        /// Whether the sheet was already dismissed when a callback ran.
        var sheetWasDismissedOnCallback: Bool?
    }

    // MARK: - Confirmation

    @Test
    func presentConfirmation_presentsSheet() {
        let request = makeRequest(log: CallbackLog())

        sut.presentConfirmation(request)

        #expect(sut.presentedSheet == .confirmation(request))
    }

    @Test
    func resolveConfirmation_confirmed_dismissesThenCallsOnConfirmOnly() {
        let log = CallbackLog()
        sut.presentConfirmation(makeRequest(log: log))

        sut.resolveConfirmation(confirmed: true)

        #expect(sut.presentedSheet == nil)
        #expect(log.confirmCount == 1)
        #expect(log.cancelCount == 0)
        #expect(log.sheetWasDismissedOnCallback == true)
    }

    @Test
    func resolveConfirmation_cancelled_callsOnCancelOnly() {
        let log = CallbackLog()
        sut.presentConfirmation(makeRequest(log: log))

        sut.resolveConfirmation(confirmed: false)

        #expect(sut.presentedSheet == nil)
        #expect(log.confirmCount == 0)
        #expect(log.cancelCount == 1)
    }

    @Test
    func presentedSheetBinding_setNil_cancelsConfirmation() {
        let log = CallbackLog()
        sut.presentConfirmation(makeRequest(log: log))

        // What SwiftUI does on a swipe-down dismiss.
        sut.presentedSheetBinding.wrappedValue = nil

        #expect(sut.presentedSheet == nil)
        #expect(log.confirmCount == 0)
        #expect(log.cancelCount == 1)
    }

    @Test
    func resolveConfirmation_twice_callsOnce() {
        let log = CallbackLog()
        sut.presentConfirmation(makeRequest(log: log))

        sut.resolveConfirmation(confirmed: true)
        sut.resolveConfirmation(confirmed: false)
        sut.presentedSheetBinding.wrappedValue = nil

        #expect(log.confirmCount == 1)
        #expect(log.cancelCount == 0)
    }

    @Test
    func resolveConfirmation_withoutConfirmation_doesNothing() {
        sut.presentedSheet = .editBudget

        sut.resolveConfirmation(confirmed: true)

        #expect(sut.presentedSheet == .editBudget)
    }

    @Test
    func presentedSheetBinding_setNil_dismissesOtherSheets() {
        sut.presentedSheet = .addTransaction

        sut.presentedSheetBinding.wrappedValue = nil

        #expect(sut.presentedSheet == nil)
    }

    private func makeRequest(log: CallbackLog) -> ConfirmationRequest {
        ConfirmationRequest(
            title: "Title",
            message: "Message",
            confirmTitle: "Confirm",
            onConfirm: { [sut] in
                log.confirmCount += 1
                log.sheetWasDismissedOnCallback = sut.presentedSheet == nil
            },
            onCancel: { log.cancelCount += 1 }
        )
    }
}
