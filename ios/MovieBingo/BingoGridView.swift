import SwiftUI

struct BingoGridView: View {
    let player: Int
    /// Called with the square's index when it is tapped. The card shows it enlarged.
    let onSelect: (Int) -> Void
    @Environment(GameStore.self) private var store

    private let spacing: CGFloat = 6
    private let letters = ["B", "I", "N", "G", "O"]

    /// Measured rather than read from the size class: an unfolded iPhone Duo reports a regular
    /// width but each half is about phone-sized, so text is sized from the card itself.
    @State private var gridWidth: CGFloat = 360

    private var labelSize: CGFloat {
        min(max((gridWidth / 5) * 0.17, 10.5), 16)
    }

    var body: some View {
        let game = store.game(for: player)
        let winners = game.winningSquares
        let picking = game.miraclePending
        let action = picking ? nil : store.action.flatMap { $0.player == player ? $0 : nil }
        let columns = Array(repeating: GridItem(.flexible(minimum: 0), spacing: spacing), count: 5)

        VStack(spacing: 4) {
            LazyVGrid(columns: columns, spacing: spacing) {
                ForEach(letters, id: \.self) { letter in
                    Text(letter)
                        .font(Theme.display(34, relativeTo: .title))
                        .foregroundStyle(Theme.pine)
                        .frame(maxWidth: .infinity)
                }
            }
            .accessibilityHidden(true)

            LazyVGrid(columns: columns, spacing: spacing) {
                ForEach(Array(store.cells(for: player).enumerated()), id: \.element.id) { index, cell in
                    SquareView(
                        cell: cell,
                        isMarked: game.marked[index],
                        isWinner: winners.contains(index),
                        isMiracle: game.miracle == index,
                        isPickable: Self.isTarget(index, game: game, action: action, picking: picking),
                        isDimmed: (picking || action != nil) && !Self.isTarget(index, game: game, action: action, picking: picking)
                            && !Self.isGiving(index, action: action),
                        isGiving: Self.isGiving(index, action: action),
                        pickColor: action == nil ? Theme.miracle : Theme.pine,
                        labelSize: labelSize
                    ) {
                        onSelect(index)
                    }
                }
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { gridWidth = $0 }
        .sensoryFeedback(.selection, trigger: game.marked)
    }

    /// While picking a miracle square, swapping or trading, the squares that can be tapped.
    private static func isTarget(_ index: Int, game: BingoGame, action: CardAction?, picking: Bool) -> Bool {
        guard index != BingoDeck.freeIndex else { return false }
        switch action {
        case .swap?:
            return !game.marked[index]
        case .trade(_, let give)?:
            return give.count < 2 ? game.isTradeable(index) && !give.contains(index) : !game.marked[index]
        case nil:
            return picking && !game.marked[index]
        }
    }

    /// Squares chosen to give up in a trade.
    private static func isGiving(_ index: Int, action: CardAction?) -> Bool {
        if case .trade(_, let give)? = action { return give.contains(index) }
        return false
    }
}

struct SquareView: View {
    let cell: BingoCell
    let isMarked: Bool
    let isWinner: Bool
    /// The free square picked with the card's Christmas Miracle, shown in blue.
    var isMiracle = false
    /// While a Christmas Miracle is being used, open squares are outlined and marked ones dimmed.
    var isPickable = false
    var isDimmed = false
    /// Chosen to give up in a trade.
    var isGiving = false
    var pickColor: Color = Theme.miracle
    let labelSize: CGFloat
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(fillColor)
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(strokeColor, lineWidth: isMarked ? 1.5 : 1)

                if isPickable {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(pickColor, style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
                        .padding(4)
                }

                if isGiving {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(Theme.berry, lineWidth: 3)
                        .padding(3)
                }

                if isMarked {
                    Circle()
                        .stroke(isMiracle ? Theme.miracle : (isWinner ? Theme.gold : Theme.berry), lineWidth: 3)
                        .opacity(isMiracle ? 0.85 : (isWinner ? 0.9 : 0.55))
                        .padding(6)
                        .rotationEffect(.degrees(-12))
                        .transition(reduceMotion ? .opacity : .scale(scale: 1.4).combined(with: .opacity))
                }

                label
                    .padding(.horizontal, 3)
                    .padding(.top, 4)
                    .padding(.bottom, 4)
            }
            .aspectRatio(1 / 1.08, contentMode: .fit)
            .contentShape(Rectangle())
            .opacity(isDimmed ? 0.55 : 1)
        }
        .buttonStyle(SquarePressStyle())
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: isMarked)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(isMarked ? .isSelected : [])
        .accessibilityHint(isGiving ? "Chosen to give up. Double-tap to change your mind"
                           : isPickable ? (pickColor == Theme.miracle ? "Double-tap to mark it free with your Christmas Miracle" : "Double-tap to choose it")
                           : "Double-tap to open it larger")
    }

    @ViewBuilder
    private var label: some View {
        let size = labelSize
        if cell.isFree {
            VStack(spacing: 0) {
                Text("Free")
                    .font(Theme.display(size * 1.7, relativeTo: .body))
                    .foregroundStyle(Theme.berry)
                Text(cell.text)
                    .font(.system(size: size, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink)
            }
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.6)
        } else {
            Text(cell.text)
                .font(.system(size: size, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
                .lineLimit(6)
                .minimumScaleFactor(0.55)
        }
    }

    private var fillColor: Color {
        if isMiracle { return Theme.miracleSoft }
        if isWinner { return Theme.goldSoft }
        if isMarked { return Theme.berrySoft }
        return Theme.paper
    }

    private var strokeColor: Color {
        if isWinner { return Theme.gold }
        if isMiracle { return Theme.miracle }
        if isMarked { return Theme.berry }
        return Theme.line
    }

    private var accessibilityText: String {
        var text = cell.isFree ? "Free square: \(cell.text)" : cell.text
        if isMiracle { text += ", Christmas Miracle free square" }
        if isWinner { text += ", part of a bingo" }
        return text
    }
}

private struct SquarePressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}
