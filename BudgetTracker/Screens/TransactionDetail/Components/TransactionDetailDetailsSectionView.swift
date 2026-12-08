import SwiftUI

struct TransactionDetailDetailsSectionView: View {
    let transaction: Transaction
    let category: Category

    var body: some View {
        CardStackSection {
            TransactionDetailInfoRow("screen.transactionDetail.details.date") {
                Text(transaction.date.formatted("EEE, dd. MMM yyyy"))
                    .textStyle(.bodyMD)
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)
            }

            TransactionDetailInfoRow("screen.transactionDetail.details.category") {
                HStack(spacing: 8) {
                    CategoryIconView(category: category, size: .small)
                    Text(category.name)
                        .textStyle(.bodyMD)
                        .foregroundStyle(Color.textPrimary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
        } header: {
            SectionLabel(leading: String(localized: "screen.transactionDetail.details.title"))
        }
    }
}

#Preview("Default") {
    TransactionDetailDetailsSectionView(
        transaction: Transaction(id: "52", amount: 29.40, vendor: "Whole Foods", categoryId: Category.groceries.id, date: .now),
        category: .groceries
    )
    .padding()
    .screenDefaults()
}

#Preview("Unknown category") {
    TransactionDetailDetailsSectionView(
        transaction: Transaction(id: "53", amount: 12.00, vendor: "Corner Shop", categoryId: "missing", date: .now),
        category: .unknown
    )
    .padding()
    .screenDefaults()
}

#Preview("Redacted") {
    TransactionDetailDetailsSectionView(
        transaction: Transaction(id: "52", amount: 29.40, vendor: "Whole Foods", categoryId: Category.groceries.id, date: .now),
        category: .groceries
    )
    .padding()
    .screenDefaults()
    .redacted(reason: .placeholder)
}
