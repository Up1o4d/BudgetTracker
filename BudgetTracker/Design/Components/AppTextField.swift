import SwiftUI

struct AppTextField: View {
    let iconSystemName: String?
    let placeholderText: String
    @Binding var text: String

    private let iconSize: CGFloat = 18

    init(iconSystemName: String? = nil, placeholderText: String, text: Binding<String>) {
        self.iconSystemName = iconSystemName
        self.placeholderText = placeholderText
        _text = text
    }

    var body: some View {
        HStack(spacing: 16) {
            if let iconSystemName = iconSystemName {
                Image(systemName: iconSystemName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: iconSize, height: iconSize)
            }
            TextField(placeholderText, text: $text)
            if !text.isEmpty {
                clearButton
            }
        }
        .frame(height: 18)
        .padding()
        .background {
            RoundedRectangle(cornerRadius: CornerRadius.field)
                .fill(Color.bgSurface)
                .stroke(Color.borderSubtle, lineWidth: 1)
                .padding(2)
        }
        .textStyle(.bodyMD)
        .foregroundStyle(Color.textSecondary)
    }

    private var clearButton: some View {
        Button { text = "" } label: {
            Image(systemName: "xmark.circle.fill")
                .resizable()
                .scaledToFit()
                .frame(width: iconSize, height: iconSize)
                // Enlarges the tap target without affecting layout.
                .contentShape(Rectangle().inset(by: -8))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("common.clear"))
    }
}

#Preview {
    VStack {
        Spacer()
        AppTextField(iconSystemName: "magnifyingglass", placeholderText: "Lorem Ipsum", text: .constant(""))
        Spacer()
        AppTextField(placeholderText: "Lorem Ipsum", text: .constant(""))
        Spacer()
        AppTextField(iconSystemName: "magnifyingglass", placeholderText: "Lorem Ipsum", text: .constant("Inserted text"))
        Spacer()
        AppTextField(placeholderText: "Lorem Ipsum", text: .constant("Inserted text"))
        Spacer()
    }
}
