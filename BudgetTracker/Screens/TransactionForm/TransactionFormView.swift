import SwiftUI

struct TransactionFormView: View {
    @Environment(\.dismiss) var dismiss
    @State var viewModel: TransactionFormViewModel

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(title: viewModel.title, onClose: { dismiss() })

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    TransactionFormAmountSectionView(amount: $viewModel.amount, currencyCode: viewModel.currencyCode)

                    LabeledSection(leading: "VENDOR") { // TODO: Localize
                        TransactionFormVendorSectionView(
                            vendor: $viewModel.vendor,
                            suggestedVendors: viewModel.suggestedVendors,
                            isLoading: viewModel.transactionsState.loadingState == .loading
                        )
                    }

                    LabeledSection(leading: "CATEGORY") { // TODO: Localize
                        TransactionFormCategorySectionView(
                            categories: viewModel.categoriesState.data,
                            selectedCategory: $viewModel.selectedCategory,
                            isLoading: viewModel.categoriesState.loadingState == .loading
                        )
                    }

                    LabeledSection(leading: "DATE") { // TODO: Localize
                        TransactionFormDateSectionView(date: $viewModel.date, quickDateOptions: viewModel.quickDateOptions)
                    }

                    Button {
                        viewModel.save()
                    } label: {
                        Text(viewModel.saveButtonTitle)
                    }
                    .buttonStyle(PrimaryButtonStyle(isFullWidth: true))
                    .disabled(!viewModel.canSave)
                }
            }
        }
        .padding(.horizontal, 16)
        .presentationDragIndicator(.visible)
        .overlay {
            if viewModel.isSaving {
                ProgressView()
            }
        }
        .screenDefaults()
        .scrollContentBackground(.hidden)
        .task { await viewModel.loadTransactions() }
        .task { await viewModel.loadCategories() }
        .alert("screen.transactionForm.error.title", isPresented: $viewModel.showErrorAlert) {
        } message: {
            Text("screen.transactionForm.error.message")
        }
    }
}

#Preview {
    TransactionFormView(viewModel: .init(
        transactionsProvider: InMemoryTransactionsProvider(),
        categoriesProvider: InMemoryCategoriesProvider(),
        appSettings: InMemoryAppSettings()
    ))
}
