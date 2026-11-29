import SwiftUI

/// The blue bar on a card while its Christmas Miracle is ready to use, or being used.
struct MiracleBar: View {
    let picking: Bool
    let action: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            (Text(picking ? "Christmas Miracle! " : "Christmas Miracle ready. ").bold().foregroundColor(Theme.miracle)
             + Text(picking ? "Tap any open square to mark it free." : "Mark any one square for free."))
                .font(Theme.body(.subheadline))
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            Button(action: action) {
                Text(picking ? "Cancel" : "Pick a square")
                    .frame(minHeight: 40)
            }
            .buttonStyle(PillButtonStyle(filled: !picking, fill: Theme.miracle))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.miracleSoft))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.miracle, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}

/// Shown when a player marks their card's hidden Christmas Miracle square.
struct MiracleOfferView: View {
    let playerName: String?
    let onPick: () -> Void
    let onLater: () -> Void

    @AccessibilityFocusState private var focused: Bool

    var body: some View {
        ZStack {
            Theme.background.opacity(0.7)
                .background(.ultraThinMaterial)
                .ignoresSafeArea()
                .onTapGesture(perform: onLater)
                .accessibilityHidden(true)

            VStack(spacing: 10) {
                if let playerName {
                    Text(playerName.uppercased())
                        .font(Theme.body(.caption, weight: .bold))
                        .tracking(1.2)
                        .foregroundStyle(Theme.pine)
                }
                Text("Christmas Miracle!")
                    .font(Theme.display(52))
                    .foregroundStyle(Theme.berry)
                    .multilineTextAlignment(.center)
                    .accessibilityFocused($focused)
                    .accessibilityAddTraits(.isHeader)
                Text("You found this card's hidden miracle square. Pick any one square to mark for free. It turns blue and counts toward a bingo.")
                    .font(Theme.body(.body))
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Button(action: onPick) {
                    Text("Pick a square").frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(PillButtonStyle(filled: true, fill: Theme.miracle))
                .padding(.top, 6)
                Button(action: onLater) {
                    Text("Later").frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(PillButtonStyle(filled: false))
            }
            .padding(.horizontal, 26)
            .padding(.vertical, 22)
            .frame(maxWidth: 360)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.paper))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Theme.miracle, lineWidth: 2))
            .shadow(color: .black.opacity(0.2), radius: 20, y: 10)
            .padding(24)
        }
        .accessibilityAddTraits(.isModal)
        .onAppear { focused = true }
    }
}
