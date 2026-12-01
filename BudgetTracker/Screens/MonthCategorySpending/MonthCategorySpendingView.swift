import SwiftUI

/// Placeholder UI — lists one category's transactions for one month.
struct MonthCategorySpendingView: View {
    @State var viewModel: MonthCategorySpendingViewModel

    var body: some View {
        Group {
            switch viewModel.viewLoadingState {
            case .loading:
                ProgressView()
            case .idle:
                content
            case .error:
                // TODO: Localize
                ContentUnavailableView("Couldn't load transactions", systemImage: "exclamationmark.triangle")
            }
        }
        .screenDefaults()
        .navigationTitle(viewModel.title)
        .task { await viewModel.loadData() }
    }

    private var content: some View {
        List {
            Section {
                MonthCategorySpendingSummarySectionView(
                    category: viewModel.category,
                    month: viewModel.month,
                    totalAmount: viewModel.totalAmount,
                    transactionCount: viewModel.transactionCount,
                    dailySpendingSums: viewModel.dailySpendingSums,
                    currency: viewModel.currency
                )
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }

            if viewModel.transactions.isEmpty {
                Section {
                    Text("No transactions") // TODO: Localize
                        .foregroundStyle(Color.textSecondary)
                }
                .listRowBackground(Color.bgSurface)
            } else {
                ForEach(viewModel.transactionsByDate.keys.sorted(by: >), id: \.self) { date in
                    Section(
                        header: SectionLabel(
                            leading: date.formatted("EEE, dd. MMM yyyy"),
                            trailing: viewModel.calculateMoneySpent(on: date).formatted(.currency(code: viewModel.currency))
                        )
                        .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                    ) {
                        ForEach(viewModel.transactionsByDate[date] ?? [], id: \.self) { transaction in
                            Button {
                                viewModel.transactionTapped(transaction)
                            } label: {
                                TransactionListCell(
                                    transaction: transaction,
                                    category: viewModel.category,
                                    currency: viewModel.currency
                                )
                            }
                            .contentShape(Rectangle())
                            .buttonStyle(.plain)
                        }
                    }
                    .listRowBackground(Color.bgSurface)
                    .listRowSeparatorTint(Color.borderSubtle)
                }
            }
        }
        .scrollContentBackground(.hidden)
    }
}

#Preview {
    NavigationStack {
        MonthCategorySpendingView(viewModel: .init(
            month: .current().previousMonth,
            category: .groceries,
            transactionsProvider: InMemoryTransactionsProvider(),
            appSettings: InMemoryAppSettings(),
            router: AppRouter()
        ))
    }
}
