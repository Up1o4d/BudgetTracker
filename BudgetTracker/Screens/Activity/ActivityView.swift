import SwiftUI

struct ActivityView: View {
    @State var viewModel: ActivityViewModel

    var body: some View {
        VStack(spacing: 16) {
            switch viewModel.viewLoadingState {
            case .loading:
                ProgressView()
            case .idle:
                searchField
                categoriesPickerView
                transactionsListView
            case .error:
                ContentUnavailableView("screen.activity.error", systemImage: "exclamationmark.triangle")
            }
        }
        .screenDefaults()
        .navigationTitle("screen.activity.title")
        .task { await viewModel.loadData() }
    }

    private var searchField: some View {
        AppTextField(
            iconSystemName: "magnifyingglass",
            placeholderText: "Search vendors", // TODO: localize this
            text: $viewModel.searchString
        )
        .padding(.horizontal, 16)
    }

    private var categoriesPickerView: some View {
        ScrollView(.horizontal) {
            HStack {
                Button(action: { viewModel.resetFilterCategories() }) {
                    // TODO: Localize string
                    Chip(text: "All", isSelected: viewModel.filterCategoryIds.isEmpty)
                }
                .buttonStyle(.plain)
                ForEach(viewModel.categoriesState.data, id: \.self) { category in
                    Button(action: { viewModel.toggleFilterCategory(category) }) {
                        Chip(
                            text: category.name,
                            systemImage: category.symbolName,
                            iconColor: Color(hex: category.colorHex),
                            isSelected: viewModel.filterCategoryIds.contains(category.id)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden)
    }

    private var transactionsListView: some View {
        List {
            ForEach(viewModel.transactionCategoriesByDate.keys.sorted(by: >), id: \.self) { date in
                CardListSection {
                    ForEach(viewModel.transactionCategoriesByDate[date] ?? [], id: \.transaction) { val in
                        Button {
                            viewModel.transactionTapped(val.transaction, category: val.category)
                        } label: {
                            TransactionListCell(
                                transaction: val.transaction,
                                category: val.category,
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
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.defaultMinListRowHeight, 0)
        .contentMargins(.bottom, 16, for: .scrollContent)
        .overlay {
            if viewModel.transactionsState.loadingState == .loading {
                ProgressView()
            }
        }
    }
}

#Preview {
    ActivityView(viewModel: .init(
        transactionsProvider: InMemoryTransactionsProvider(),
        categoriesProvider: InMemoryCategoriesProvider(),
        appSettings: InMemoryAppSettings(),
        router: AppRouter()
    ))
}
