import SwiftUI

/// A label/value row in the Transaction Detail Details card. The label sits in a fixed-width
/// column so values line up across rows; the row supplies its own padding for `CardStackSection`.
struct TransactionDetailInfoRow<Value: View>: View {
    private static var labelWidth: CGFloat { 82 }

    private let label: LocalizedStringKey
    private let value: Value

    init(_ label: LocalizedStringKey, @ViewBuilder value: () -> Value) {
        self.label = label
        self.value = value()
    }

    var body: some View {
        HStack(spacing: 12) {
            Text(label)
                .textStyle(.eyebrow)
                .foregroundStyle(Color.textSecondary)
                .frame(width: Self.labelWidth, alignment: .leading)

            value
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 13)
        .padding(.horizontal, 16)
    }
}

#Preview {
    CardStackSection {
        TransactionDetailInfoRow("Date") {
            Text("Tue, 08. Dec 2026")
        }
        TransactionDetailInfoRow("Category") {
            Text("Groceries")
        }
    }
    .padding()
    .screenDefaults()
}
