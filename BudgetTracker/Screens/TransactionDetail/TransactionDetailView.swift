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
        .toolbar {
            if viewModel.transaction != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    editButton
                }
                .sharedBackgroundVisibility(.hidden)
            }
        }
        .task { await viewModel.loadData() }
    }

    /// Outlined pill matching the design; opts out of the toolbar's glass background.
    private var editButton: some View {
        Button {
            // TODO: Present the Edit Transaction sheet once it exists
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "pencil")
                    .imageScale(.small)
                Text(String(localized: "screen.transactionDetail.edit"))
            }
            .textStyle(.eyebrow)
            .foregroundStyle(Color.textPrimary)
            .padding(.vertical, 7)
            .padding(.horizontal, 12)
            .overlay(Capsule().stroke(Color.borderSubtle, lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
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
