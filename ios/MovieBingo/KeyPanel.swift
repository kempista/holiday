import SwiftUI

/// The key at the bottom of the screen: what the circles, colors and numbers mean,
/// and what Small Town and Big Screen cards are.
struct KeyPanel: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Key")
                .font(Theme.body(.headline, weight: .bold))
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)

            VStack(alignment: .leading, spacing: 10) {
                KeyRow(swatch: .marked, title: "Red circle: marked.",
                       detail: "You saw it happen. Tap any square to see it larger, then tap Mark it. Tap it again to Unmark.")
                KeyRow(swatch: .bingo, title: "Gold: a bingo.",
                       detail: "Five marked in a row, a column or a diagonal. Keep going for more lines, or mark every square for a blackout.")
                KeyRow(swatch: .miracle, title: "Blue: a Christmas Miracle.",
                       detail: "Every card hides one miracle square. Mark it and pick any one other square to mark for free, right then. It turns blue, counts toward a bingo, and can't be changed.")
                KeyRow(swatch: .free, title: "Free square.",
                       detail: "Always marked: “Snow on the ground” on Small Town cards, “It's Christmas” on Big Screen cards.")
                KeyRow(swatch: .swap, title: "Swaps.",
                       detail: "Before you mark anything, you can swap up to 10 squares you don't like for new ones. During the movie, tap Trade 2 for 1 to give up two marked squares and replace one open square. Squares in a bingo, the blue miracle square and the free square can't be traded.")
                KeyRow(swatch: .score, title: "Score.",
                       detail: "One point for every square you mark (the free square doesn't count). When the movie ends, tap Movie's over: a bingo wins, and if nobody has one, the most squares marked wins.")
                KeyRow(swatch: .number, title: "Card number.",
                       detail: "The same number and style deal the same card on any phone. Share yours so a friend can play the very same card.")
            }

            Divider().overlay(Theme.line)

            VStack(alignment: .leading, spacing: 8) {
                (Text("Small Town").bold().foregroundColor(Theme.ink)
                 + Text(" cards are for the cozy made-for-TV Christmas romance, from the opening in a big-city office to the kiss in the snow: inheriting a family business, a red pickup truck, baking Christmas cookies, lines like “This town grows on you,” and a few rarer moments only these movies have, like a secret prince. Expect to fill a card."))
                (Text("Big Screen").bold().foregroundColor(Theme.ink)
                 + Text(" cards are for any holiday movie, from Elf to Die Hard: picking out a tree at the lot, a family argument at dinner, lines like “Merry Christmas, everybody!”, nods to famous classics, and rarer moments like green leaves on the trees in December. Nothing on a Big Screen card depends on watching one particular film."))
            }
            .font(Theme.body(.subheadline))
            .foregroundStyle(Theme.muted)
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.paper))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line, lineWidth: 1))
    }
}

private struct KeyRow: View {
    let swatch: KeySwatch.Kind
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            KeySwatch(kind: swatch)
                .accessibilityHidden(true)
            (Text(title).bold().foregroundColor(Theme.ink) + Text(" " + detail))
                .font(Theme.body(.subheadline))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

/// A tiny square drawn the same way as the squares on the card.
private struct KeySwatch: View {
    enum Kind { case marked, bingo, miracle, free, swap, score, number }
    let kind: Kind

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(fill)
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(stroke, style: StrokeStyle(lineWidth: kind == .number ? 1 : 1.5, dash: kind == .number ? [3, 2] : []))
            switch kind {
            case .marked, .bingo, .miracle:
                Circle()
                    .stroke(kind == .bingo ? Theme.gold : (kind == .miracle ? Theme.miracle : Theme.berry), lineWidth: 3)
                    .opacity(kind == .bingo ? 0.9 : 0.6)
                    .padding(6)
                    .rotationEffect(.degrees(-12))
            case .free:
                Text("Free")
                    .font(Theme.display(15, relativeTo: .caption))
                    .foregroundStyle(Theme.berry)
            case .swap:
                Image(systemName: "arrow.left.arrow.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.pine)
            case .score:
                Text("12")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.berry)
            case .number:
                Text("0350")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(Theme.muted)
            }
        }
        .frame(width: 40, height: 40)
    }

    private var fill: Color {
        switch kind {
        case .marked, .free: Theme.berrySoft
        case .bingo: Theme.goldSoft
        case .miracle: Theme.miracleSoft
        case .swap, .score, .number: Theme.paper
        }
    }

    private var stroke: Color {
        switch kind {
        case .marked, .free: Theme.berry
        case .bingo: Theme.gold
        case .miracle: Theme.miracle
        case .swap, .score, .number: Theme.line
        }
    }
}
