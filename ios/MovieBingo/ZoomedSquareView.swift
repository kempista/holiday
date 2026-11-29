import SwiftUI

/// A square shown enlarged over the whole card, so it is easy to read.
/// The player marks or unmarks it from here, or closes it.
struct ZoomedSquareView: View {
    let cell: BingoCell
    let isMarked: Bool
    let isWinner: Bool
    var isMiracle = false
    var foundMiracle = false
    let onToggle: () -> Void
    let onClose: () -> Void

    @AccessibilityFocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 14) {
            tags
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer(minLength: 0)

            VStack(spacing: 4) {
                if cell.isFree {
                    Text("Free")
                        .font(Theme.display(46, relativeTo: .largeTitle))
                        .foregroundStyle(Theme.berry)
                }
                Text(cell.text)
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.5)
                    .accessibilityFocused($focused)
            }
            .frame(maxWidth: .infinity)

            Spacer(minLength: 0)

            HStack(spacing: 8) {
                if !cell.isFree && !isMiracle {
                    Button(action: onToggle) {
                        Text(isMarked ? "Unmark" : "Mark it")
                            .frame(maxWidth: .infinity, minHeight: 52)
                    }
                    .buttonStyle(PillButtonStyle(filled: !isMarked))
                }
                Button(action: onClose) {
                    Text(cell.isFree ? "Close (always marked)" : (isMiracle ? "Close (locked in)" : "Close"))
                        .frame(maxWidth: .infinity, minHeight: 52)
                }
                .buttonStyle(PillButtonStyle(filled: false))
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(isMiracle ? Theme.miracleSoft : (isWinner ? Theme.goldSoft : (isMarked ? Theme.berrySoft : Theme.paper)))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(isWinner ? Theme.gold : (isMiracle ? Theme.miracle : (isMarked ? Theme.berry : Theme.line)), lineWidth: 2)
        )
        .overlay(alignment: .top) {
            CandyStripe()
                .frame(height: 5)
                .padding(.horizontal, 18)
                .accessibilityHidden(true)
        }
        .shadow(color: .black.opacity(0.18), radius: 16, y: 8)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, onClose)
        .onAppear { focused = true }
    }

    @ViewBuilder
    private var tags: some View {
        HStack(spacing: 6) {
            if cell.isFree { tag("Free square", symbol: nil, tint: Theme.berry) }
            if isMiracle {
                statusTag("Christmas Miracle", fill: Theme.miracle, text: .white)
                tag("Can't be changed", symbol: "lock.fill", tint: Theme.miracle)
            }
            if foundMiracle { tag("Found the hidden miracle", symbol: "sparkles", tint: Theme.miracle) }
            if isWinner {
                statusTag("Part of a bingo", fill: Theme.gold, text: Theme.ink)
            } else if isMarked && !cell.isFree && !isMiracle {
                statusTag("Marked", fill: Theme.berry, text: .white)
            }
        }
        .frame(minHeight: 26)
    }

    private func tag(_ title: String, symbol: String?, tint: Color) -> some View {
        HStack(spacing: 5) {
            if let symbol {
                Image(systemName: symbol).foregroundStyle(tint)
            }
            Text(title).foregroundStyle(Theme.ink)
        }
        .font(Theme.body(.caption, weight: .bold))
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(Capsule().fill(Theme.background))
        .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
    }

    private func statusTag(_ title: String, fill: Color, text: Color) -> some View {
        Text(title)
            .font(Theme.body(.caption, weight: .bold))
            .foregroundStyle(text)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Capsule().fill(fill))
    }
}
