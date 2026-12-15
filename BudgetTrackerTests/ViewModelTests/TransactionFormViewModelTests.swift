@testable import BudgetTracker
import Foundation
import Testing

struct TransactionFormViewModelTests {
    let transactionsProvider: MockTransactionsProvider
    let categoriesProvider: MockCategoriesProvider
    let appSettings: InMemoryAppSettings

    init() {
        transactionsProvider = MockTransactionsProvider()
        categoriesProvider = MockCategoriesProvider()
        appSettings = InMemoryAppSettings()
    }

    private let original = Transaction(
        id: "edit-1", amount: 12.5, vendor: "Whole Foods", categoryId: Category.groceries.id,
        date: Date(timeIntervalSince1970: 1_700_000_000)
    )

    private func makeSUT(
        mode: TransactionFormViewModel.Mode = .add,
        onSaved: (() -> Void)? = nil
    ) -> TransactionFormViewModel {
        TransactionFormViewModel(
            mode: mode,
            transactionsProvider: transactionsProvider,
            categoriesProvider: categoriesProvider,
            appSettings: appSettings,
            onSaved: onSaved
        )
    }

    // MARK: - Initial state

    @Test
    func initialState() {
        let sut = makeSUT()
        #expect(sut.amount == nil)
        #expect(sut.vendor == "")
        #expect(sut.selectedCategory == nil)
        #expect(sut.isSaving == false)
        #expect(sut.isFormValid == false)
        #expect(sut.transactionsState.data.isEmpty)
        #expect(sut.categoriesState.data.isEmpty)
    }

    // MARK: - isFormValid

    @Test
    func isFormValid_falseWhenVendorAndAmountAreEmpty() {
        let sut = makeSUT()
        #expect(sut.isFormValid == false)
    }

    @Test
    func isFormValid_falseWhenAmountMissing() {
        let sut = makeSUT()
        sut.vendor = "Coffee Shop"
        #expect(sut.isFormValid == false)
    }

    @Test
    func isFormValid_falseWhenVendorIsBlank() {
        let sut = makeSUT()
        sut.vendor = "   "
        sut.amount = 5
        #expect(sut.isFormValid == false)
    }

    @Test
    func isFormValid_falseWhenCategoryMissing() {
        let sut = makeSUT()
        sut.vendor = "vendor"
        sut.amount = 5
        #expect(sut.isFormValid == false)
    }

    @Test
    func isFormValid_trueWhenVendorAmountAndCategoryPresent() {
        let sut = makeSUT()
        sut.vendor = "Coffee Shop"
        sut.amount = 5
        sut.selectedCategory = .dining
        #expect(sut.isFormValid == true)
    }

    // MARK: - currencyCode

    @Test
    func currencyCode_reflectsAppSettings() {
        appSettings.currency = "EUR"
        let sut = makeSUT()
        #expect(sut.currencyCode == "EUR")
    }

    // MARK: - suggestedVendors

    @Test
    func suggestedVendors_emptyWhenNoTransactionsLoaded() {
        let sut = makeSUT()
        #expect(sut.suggestedVendors.isEmpty)
    }

    @Test
    func suggestedVendors_dedupesPreservingFirstOccurrenceOrder() async {
        transactionsProvider.stubbedTransactions = [
            Transaction(id: "1", amount: 10, vendor: "Whole Foods", categoryId: "groceries", date: .now),
            Transaction(id: "2", amount: 20, vendor: "Sushi Bar", categoryId: "dining", date: .now),
            Transaction(id: "3", amount: 30, vendor: "Whole Foods", categoryId: "groceries", date: .now),
        ]
        let sut = makeSUT()
        await sut.loadTransactions()
        await waitUntil { sut.transactionsState.data.count == 3 }

        #expect(sut.suggestedVendors == ["Whole Foods", "Sushi Bar"])
    }

    @Test
    func suggestedVendors_limitedToSix() async {
        transactionsProvider.stubbedTransactions = (1 ... 8).map { index in
            Transaction(id: "\(index)", amount: 10, vendor: "Vendor \(index)", categoryId: "groceries", date: .now)
        }
        let sut = makeSUT()
        await sut.loadTransactions()
        await waitUntil { sut.transactionsState.data.count == 8 }

        #expect(sut.suggestedVendors.count == 6)
    }

    // MARK: - loadTransactions()

    @Test
    func loadTransactions_populatesTransactionsState() async {
        let transactions = [
            Transaction(id: "1", amount: 10, vendor: "A", categoryId: "groceries", date: .now),
        ]
        transactionsProvider.stubbedTransactions = transactions
        let sut = makeSUT()

        await sut.loadTransactions()
        await waitUntil { sut.transactionsState.data == transactions }

        #expect(sut.transactionsState.data == transactions)
    }

    @Test
    func loadTransactions_reusesExistingStreamOnSecondCall() async {
        let sut = makeSUT()
        await sut.loadTransactions()
        await sut.loadTransactions()

        #expect(transactionsProvider.transactionsStreamCallCount == 1)
        #expect(transactionsProvider.fetchTransactionsCallCount == 2)
    }

    // MARK: - loadCategories()

    @Test
    func loadCategories_populatesCategoriesState() async {
        let categories: [BudgetTracker.Category] = [.groceries, .dining]
        categoriesProvider.stubbedCategories = categories
        let sut = makeSUT()

        await sut.loadCategories()
        await waitUntil { sut.categoriesState.data == categories }

        #expect(sut.categoriesState.data == categories)
    }

    @Test
    func loadCategories_reusesExistingStreamOnSecondCall() async {
        let sut = makeSUT()
        await sut.loadCategories()
        await sut.loadCategories()

        #expect(categoriesProvider.categoriesStreamCallCount == 1)
        #expect(categoriesProvider.fetchCategoriesCallCount == 2)
    }

    // MARK: - save()

    @Test
    func save_doesNothingWhenFormIsInvalid() {
        let sut = makeSUT()
        sut.vendor = "Coffee Shop"
        // amount and selectedCategory left unset.

        sut.save()

        #expect(transactionsProvider.stubbedTransactions.isEmpty)
        #expect(sut.isSaving == false)
    }

    @Test
    func save_doesNothingWhenCategoryMissing() {
        let sut = makeSUT()
        sut.vendor = "Coffee Shop"
        sut.amount = 5
        // selectedCategory left unset.

        sut.save()

        #expect(transactionsProvider.stubbedTransactions.isEmpty)
    }

    @Test
    func save_addsTrimmedTransactionWhenFormIsValid() async throws {
        let sut = makeSUT()
        sut.vendor = "  Coffee Shop  "
        sut.amount = 5
        sut.selectedCategory = .dining
        let fixedDate = Date(timeIntervalSince1970: 1_700_000_000)
        sut.date = fixedDate

        sut.save()
        await waitUntil { transactionsProvider.stubbedTransactions.count == 1 }

        let saved = try #require(transactionsProvider.stubbedTransactions.first)
        #expect(saved.vendor == "Coffee Shop")
        #expect(saved.amount == 5)
        #expect(saved.categoryId == "dining")
        #expect(saved.date == fixedDate)
    }

    @Test
    func save_callsOnSavedAfterAdding() async {
        var savedCallCount = 0
        let sut = makeSUT(onSaved: { savedCallCount += 1 })
        sut.vendor = "Coffee Shop"
        sut.amount = 5
        sut.selectedCategory = .dining

        sut.save()
        await waitUntil { savedCallCount == 1 }

        #expect(savedCallCount == 1)
    }

    @Test
    func save_resetsIsSavingAfterCompletion() async {
        let sut = makeSUT()
        sut.vendor = "Coffee Shop"
        sut.amount = 5
        sut.selectedCategory = .dining

        sut.save()
        await waitUntil { transactionsProvider.stubbedTransactions.count == 1 }

        #expect(sut.isSaving == false)
    }

    @Test
    func save_setsShowErrorAlertAndSkipsOnSavedWhenSaveFails() async {
        var savedCallCount = 0
        let sut = makeSUT(onSaved: { savedCallCount += 1 })
        transactionsProvider.stubbedError = NSError(domain: "test", code: 0)
        sut.vendor = "Coffee Shop"
        sut.amount = 5
        sut.selectedCategory = .dining

        sut.save()
        await waitUntil { sut.showErrorAlert }

        #expect(sut.showErrorAlert == true)
        #expect(savedCallCount == 0)
        #expect(sut.isSaving == false)
        #expect(transactionsProvider.stubbedTransactions.isEmpty)
    }

    // MARK: - Edit mode

    @Test
    func init_editMode_prefillsFormFromTransaction() {
        let sut = makeSUT(mode: .edit(original, .groceries))

        #expect(sut.amount == original.amount)
        #expect(sut.vendor == original.vendor)
        #expect(sut.selectedCategory == .groceries)
        #expect(sut.date == original.date)
        #expect(sut.isFormValid)
    }

    @Test
    func hasChanges_addMode_alwaysTrue() {
        let sut = makeSUT()
        #expect(sut.hasChanges)
    }

    @Test
    func hasChanges_editMode_falseUntilAFieldChanges() {
        let sut = makeSUT(mode: .edit(original, .groceries))
        #expect(sut.hasChanges == false)

        sut.amount = 99
        #expect(sut.hasChanges)

        sut.amount = original.amount
        sut.selectedCategory = .dining
        #expect(sut.hasChanges)
    }

    @Test
    func hasChanges_editMode_ignoresSurroundingWhitespaceInVendor() {
        let sut = makeSUT(mode: .edit(original, .groceries))
        sut.vendor = "  \(original.vendor)  "
        #expect(sut.hasChanges == false)
    }

    @Test
    func canSave_editMode_falseWithoutChanges() {
        let sut = makeSUT(mode: .edit(original, .groceries))
        #expect(sut.canSave == false)

        sut.vendor = "Trader Joe's"
        #expect(sut.canSave)
    }

    @Test
    func canSave_addMode_followsFormValidity() {
        let sut = makeSUT()
        #expect(sut.canSave == false)

        sut.vendor = "Coffee Shop"
        sut.amount = 5
        sut.selectedCategory = .dining
        #expect(sut.canSave)
    }

    @Test
    func titles_reflectMode() {
        let add = makeSUT()
        let edit = makeSUT(mode: .edit(original, .groceries))

        #expect(String(localized: add.title) == String(localized: "screen.transactionForm.title"))
        #expect(String(localized: add.saveButtonTitle) == String(localized: "screen.transactionForm.save"))
        #expect(String(localized: edit.title) == String(localized: "screen.transactionForm.title.edit"))
        #expect(String(localized: edit.saveButtonTitle) == String(localized: "screen.transactionForm.saveChanges"))
    }

    // MARK: - save() edit mode

    @Test
    func save_editMode_updatesTransactionKeepingId() async throws {
        transactionsProvider.stubbedTransactions = [original]
        let sut = makeSUT(mode: .edit(original, .groceries))
        sut.vendor = "  Trader Joe's  "
        sut.amount = 30
        sut.selectedCategory = .dining

        sut.save()
        await waitUntil { !transactionsProvider.updatedTransactions.isEmpty }

        let expected = Transaction(id: original.id, amount: 30, vendor: "Trader Joe's", categoryId: Category.dining.id, date: original.date)
        #expect(transactionsProvider.updatedTransactions == [expected])
        #expect(transactionsProvider.stubbedTransactions == [expected])
    }

    @Test
    func save_editMode_callsOnSaved() async {
        transactionsProvider.stubbedTransactions = [original]
        var savedCallCount = 0
        let sut = makeSUT(mode: .edit(original, .groceries), onSaved: { savedCallCount += 1 })
        sut.amount = 30

        sut.save()
        await waitUntil { savedCallCount == 1 }

        #expect(savedCallCount == 1)
        #expect(sut.isSaving == false)
    }

    @Test
    func save_editMode_notFoundShowsErrorAlert() async {
        var savedCallCount = 0
        let sut = makeSUT(mode: .edit(original, .groceries), onSaved: { savedCallCount += 1 })
        sut.amount = 30

        sut.save()
        await waitUntil { sut.showErrorAlert }

        #expect(sut.showErrorAlert)
        #expect(savedCallCount == 0)
        #expect(transactionsProvider.stubbedTransactions.isEmpty)
    }

    // MARK: - loadCategories() selection refresh

    @Test
    func loadCategories_replacesSelectedCategoryWithStoredVersion() async {
        let renamedGroceries = BudgetTracker.Category(
            id: Category.groceries.id, name: "Food", symbolName: "fork.knife", colorHex: "#000000"
        )
        categoriesProvider.stubbedCategories = [renamedGroceries, .dining]
        let sut = makeSUT(mode: .edit(original, .groceries))

        await sut.loadCategories()
        await waitUntil { sut.selectedCategory == renamedGroceries }

        #expect(sut.selectedCategory == renamedGroceries)
    }

    @Test
    func loadCategories_leavesSelectionUnchangedWhenAlreadyCurrent() async {
        categoriesProvider.stubbedCategories = Category.all
        let sut = makeSUT()
        sut.selectedCategory = .dining

        await sut.loadCategories()
        await waitUntil { sut.categoriesState.data == Category.all }

        #expect(sut.selectedCategory == .dining)
    }

    // MARK: - quickDateOptions

    @Test
    func quickDateOptions_returnsThreeOffsets() {
        let sut = makeSUT()
        #expect(sut.quickDateOptions.map(\.daysAgo) == [0, 1, 2])
    }
}
