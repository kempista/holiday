import SwiftUI

/// The blue bar on a card while its player picks their Christmas Miracle square. There is no
/// cancel: the pick has to be made now.
struct MiracleBar: View {
    var body: some View {
        (Text("Christmas Miracle! ").bold().foregroundColor(Theme.miracle)
         + Text("Tap any open square to mark it free. Your pick can't be changed."))
            .font(Theme.body(.subheadline))
            .foregroundStyle(Theme.ink)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.miracleSoft))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.miracle, lineWidth: 1))
            .accessibilityAddTraits(.updatesFrequently)
    }
}

/// Shown when a player marks their card's hidden Christmas Miracle square.
struct MiracleOfferView: View {
    let playerName: String?
    let onPick: () -> Void

    @AccessibilityFocusState private var focused: Bool

    var body: some View {
        ZStack {
            Theme.background.opacity(0.7)
                .background(.ultraThinMaterial)
                .ignoresSafeArea()
                .onTapGesture(perform: onPick)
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
                Text("You found this card's hidden miracle square. Pick any one open square to mark for free right now. It turns blue, counts toward a bingo, and can't be changed.")
                    .font(Theme.body(.body))
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Button(action: onPick) {
                    Text("Pick a square").frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(PillButtonStyle(filled: true, fill: Theme.miracle))
                .padding(.top, 6)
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


/// The green bar for swapping squares before the movie, or trading two marked squares for one.
struct SwapBar: View {
    /// Nil: offering pre-movie swaps. Otherwise what the player is doing now.
    let action: CardAction?
    let swapsLeft: Int
    let buttonAction: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            (Text(title).bold().foregroundColor(Theme.pine) + Text(" " + detail))
                .font(Theme.body(.subheadline))
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            Button(action: buttonAction) {
                Text(buttonTitle).frame(minHeight: 40)
            }
            .buttonStyle(PillButtonStyle(filled: action == nil, fill: Theme.pine))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.pine.opacity(0.12)))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.pine, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }

    private var swaps: String { "\(swapsLeft) \(swapsLeft == 1 ? "swap" : "swaps") left." }

    private var title: String {
        switch action {
        case nil: "Before the movie starts,"
        case .swap?: "Swapping."
        case .trade?: "Trade 2 for 1."
        }
    }

    private var detail: String {
        switch action {
        case nil: "you can swap up to \(BingoDeck.maxPreSwaps) squares you don't like. " + swaps
        case .swap?: "Tap squares to replace them with new ones. " + swaps
        case .trade(_, let give)?:
            give.count < 2
                ? "Tap \(2 - give.count) marked \(give.isEmpty ? "squares" : "square") to give up."
                : "Now tap an open square to replace it with a new one."
        }
    }

    private var buttonTitle: String {
        switch action {
        case nil: "Swap squares"
        case .swap?: "Done"
        case .trade?: "Cancel"
        }
    }
}
