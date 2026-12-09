import SwiftUI

/// A single transaction: summary card plus a Details card.
struct TransactionDetailView: View {
    @State var viewModel: TransactionDetailViewModel

    var body: some View {
        Group {
            if let transaction = viewModel.transaction {
                content(for: transaction)
            } else {
                // TODO: Localize
                ContentUnavailableView("Transaction not found", systemImage: "questionmark.circle")
            }
        }
        .screenDefaults()
        .navigationTitle("Transaction") // TODO: Localize
        .task { await viewModel.loadData() }
    }

    private func content(for transaction: Transaction) -> some View {
        ScrollView {
            VStack(spacing: 14) {
                TransactionDetailSummarySectionView(
                    transaction: transaction,
                    category: viewModel.category,
                    currency: viewModel.currency
                )

                LabeledSection(leading: String(localized: "screen.transactionDetail.details.title")) {
                    TransactionDetailDetailsSectionView(
                        transaction: transaction,
                        category: viewModel.category
                    )
                }
            }
            .padding(16)
        }
    }
}

#Preview {
    NavigationStack {
        TransactionDetailView(viewModel: .init(
            transaction: Transaction(id: "52", amount: 29.40, vendor: "Whole Foods", categoryId: Category.groceries.id, date: .now),
            category: .groceries,
            transactionsProvider: InMemoryTransactionsProvider(),
            categoriesProvider: InMemoryCategoriesProvider(),
            appSettings: InMemoryAppSettings()
        ))
    }
}
