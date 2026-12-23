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
            MonthCategorySpendingSummarySectionView(
                category: viewModel.category,
                month: viewModel.month,
                totalAmount: viewModel.totalAmount,
                transactionCount: viewModel.transactionCount,
                dailySpendingSums: viewModel.dailySpendingSums,
                currency: viewModel.currency
            )
            .padding(.top, 16)
            .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)

            if viewModel.transactions.isEmpty {
                CardListSection {
                    Text("No transactions") // TODO: Localize
                        .foregroundStyle(Color.textSecondary)
                        .padding(16)
                }
            } else {
                ForEach(viewModel.transactionsByDate.keys.sorted(by: >), id: \.self) { date in
                    CardListSection {
                        ForEach(viewModel.transactionsByDate[date] ?? [], id: \.self) { transaction in
                            Button {
                                viewModel.transactionTapped(transaction)
                            } label: {
                                TransactionListCell(
                                    transaction: transaction,
                                    category: viewModel.category,
                                    currency: viewModel.currency
                                )
                                .padding(.vertical, 13)
                                .padding(.horizontal, 16)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    } header: {
                        SectionLabel(
                            leading: date.formatted("EEE, dd. MMM yyyy"),
                            trailing: viewModel.calculateMoneySpent(on: date).formatted(.currency(code: viewModel.currency))
                        )
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.defaultMinListRowHeight, 0)
        .contentMargins(.bottom, 16, for: .scrollContent)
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
