import SwiftUI

/// Placeholder UI — shows a single transaction's fields.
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
        // TODO: Localize labels
        VStack(alignment: .leading, spacing: 8) {
            Text(transaction.vendor)
                .textStyle(.displayXL)
            Text(transaction.amount, format: .currency(code: viewModel.currency))
            Text("Category: \(viewModel.category.name)")
            Text("Date: \(transaction.date.formatted("EEE, dd. MMM yyyy"))")
            Text("ID: \(transaction.id)")
                .foregroundStyle(Color.textSecondary)
            Spacer()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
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
