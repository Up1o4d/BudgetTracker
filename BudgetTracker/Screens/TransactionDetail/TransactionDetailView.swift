import SwiftUI

/// A single transaction: summary card, a Details card, and a Delete button.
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
        // Leaving mid-delete would let the post-delete pop remove the parent screen instead.
        // Hiding the back button also disables the swipe-back gesture.
        .navigationBarBackButtonHidden(viewModel.isDeleting)
        .toolbar {
            if viewModel.transaction != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    editButton
                }
                .sharedBackgroundVisibility(.hidden)
            }
        }
        .alert("screen.transactionDetail.delete.error.title", isPresented: $viewModel.showDeleteErrorAlert) {
        } message: {
            Text("screen.transactionDetail.delete.error.message")
        }
        .task { await viewModel.loadData() }
    }

    /// Outlined pill matching the design; opts out of the toolbar's glass background.
    private var editButton: some View {
        Button {
            viewModel.editTapped()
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
        .disabled(viewModel.isDeleting)
    }

    private var deleteButton: some View {
        Button(role: .destructive) {
            viewModel.deleteTapped()
        } label: {
            Label(String(localized: "screen.transactionDetail.delete"), systemImage: "trash")
        }
        .buttonStyle(DestructiveButtonStyle(isFullWidth: true, isLoading: viewModel.isDeleting))
        .disabled(viewModel.isDeleting)
        // Attached to the button (not the screen) so the iOS 26+ popover presentation points at it.
        .confirmationDialog(
            viewModel.deleteConfirmationTitle,
            isPresented: $viewModel.isConfirmingDelete,
            titleVisibility: .visible
        ) {
            Button(String(localized: "screen.transactionDetail.delete"), role: .destructive) {
                Task { await viewModel.confirmDelete() }
            }
        } message: {
            Text("screen.transactionDetail.delete.confirm.message")
        }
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

                // Destructive action last, set apart from the content above.
                deleteButton
                    .padding(.top, 10)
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
            appSettings: InMemoryAppSettings(),
            router: AppRouter()
        ))
    }
}
