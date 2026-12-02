import SwiftUI

struct TransactionDetailSummarySectionView: View {
    let transaction: Transaction
    let category: Category
    let currency: String

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            headerSection
            amountSection
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardBackground(tint: Color(hex: category.colorHex))
    }

    private var headerSection: some View {
        HStack(spacing: 12) {
            CategoryIconView(category: category, size: .large)
            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.vendor)
                    .textStyle(.titleMD)
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Text(category.name)
                    .textStyle(.bodySM)
                    .foregroundStyle(Color.textSecondary)
            }
        }
    }

    private var amountSection: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(transaction.amount, format: .currency(code: currency))
                .textStyle(.displayXL)
                .foregroundStyle(Color.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.1)
                .fixedSize(horizontal: false, vertical: true)
            Text(transaction.date.formatted("EEE, dd. MMM yyyy"))
                .textStyle(.bodyXS)
                .foregroundStyle(Color.textSecondary)
        }
    }
}

#Preview("Default") {
    TransactionDetailSummarySectionView(
        transaction: Transaction(id: "52", amount: 29.40, vendor: "Whole Foods", categoryId: Category.groceries.id, date: .now),
        category: .groceries,
        currency: "USD"
    )
    .padding()
}

#Preview("Long vendor") {
    TransactionDetailSummarySectionView(
        transaction: Transaction(id: "53", amount: 1234.56, vendor: "A very long vendor name that does not fit on one line", categoryId: Category.groceries.id, date: .now),
        category: .groceries,
        currency: "USD"
    )
    .padding()
}

#Preview("Redacted") {
    TransactionDetailSummarySectionView(
        transaction: Transaction(id: "52", amount: 29.40, vendor: "Whole Foods", categoryId: Category.groceries.id, date: .now),
        category: .groceries,
        currency: "USD"
    )
    .padding()
    .redacted(reason: .placeholder)
}
