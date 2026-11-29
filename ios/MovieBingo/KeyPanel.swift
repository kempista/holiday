import SwiftUI

/// The key at the bottom of the screen: what the star, circles and colors mean,
/// and what Small Town and Big Screen cards are.
struct KeyPanel: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Key")
                .font(Theme.body(.headline, weight: .bold))
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)

            VStack(alignment: .leading, spacing: 10) {
                KeyRow(swatch: .rare, title: "Star: a rare moment.",
                       detail: "Something that can happen in any holiday movie, but only some have it. On Big Screen cards.")
                KeyRow(swatch: .movie, title: "TV: a holiday classic.",
                       detail: "A nod to a famous Christmas movie like Die Hard, Love Actually, Home Alone or Elf. On Big Screen cards.")
                KeyRow(swatch: .marked, title: "Red circle: marked.",
                       detail: "You saw it happen. Tap any square to see it larger, then Mark it or Unmark.")
                KeyRow(swatch: .bingo, title: "Gold: part of a bingo.",
                       detail: "Five in a row, a column or a diagonal.")
                KeyRow(swatch: .free, title: "Free square.",
                       detail: "The center is always marked. On Small Town cards there is always snow on the ground; on Big Screen cards, it's Christmas.")
                KeyRow(swatch: .number, title: "Card number.",
                       detail: "The same number and style deal the same card on any phone, in the app or on the web.")
            }

            Divider().overlay(Theme.line)

            VStack(alignment: .leading, spacing: 8) {
                (Text("Small Town").bold().foregroundColor(Theme.ink)
                 + Text(" cards are for the cozy made-for-TV Christmas romance: the big-city career woman heading home, the family business in trouble, flour on someone's face, and a few rarer moments only these movies have, like a secret prince or a 90s sitcom star cameo. Expect to fill a card."))
                (Text("Big Screen").bold().foregroundColor(Theme.ink)
                 + Text(" cards are for any holiday movie, from Elf to Die Hard: everyday holiday moments, nods to the famous classics (TV), and rarer moments marked with a star, like green leaves on the trees in December or someone falling into water fully dressed. Nothing on a Big Screen card depends on watching one particular film."))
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
    enum Kind { case rare, movie, marked, bingo, free, number }
    let kind: Kind

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(fill)
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(stroke, style: StrokeStyle(lineWidth: kind == .number ? 1 : 1.5, dash: kind == .number ? [3, 2] : []))
            switch kind {
            case .rare:
                Image(systemName: "star.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.gold)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .padding(3)
            case .movie:
                Image(systemName: "tv")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Theme.pine)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(4)
            case .marked, .bingo:
                Circle()
                    .stroke(kind == .bingo ? Theme.gold : Theme.berry, lineWidth: 3)
                    .opacity(kind == .bingo ? 0.9 : 0.6)
                    .padding(6)
                    .rotationEffect(.degrees(-12))
            case .free:
                Text("Free")
                    .font(Theme.display(15, relativeTo: .caption))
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
        case .rare, .movie, .number: Theme.paper
        }
    }

    private var stroke: Color {
        switch kind {
        case .marked, .free: Theme.berry
        case .bingo: Theme.gold
        case .rare, .movie, .number: Theme.line
        }
    }
}
