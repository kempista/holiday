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
}

struct SquareView: View {
    let cell: BingoCell
    let isMarked: Bool
    let isWinner: Bool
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

                if isMarked {
                    Circle()
                        .stroke(isWinner ? Theme.gold : Theme.berry, lineWidth: 3)
                        .opacity(isWinner ? 0.9 : 0.55)
                        .padding(6)
                        .rotationEffect(.degrees(-12))
                        .transition(reduceMotion ? .opacity : .scale(scale: 1.4).combined(with: .opacity))
                }

                label
                    .padding(.horizontal, 3)
                    .padding(.top, cell.isMovieNod || cell.isRare ? 11 : 4)
                    .padding(.bottom, 4)
            }
            .overlay(alignment: .topLeading) {
                if cell.isMovieNod {
                    Image(systemName: "tv")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(Theme.pine)
                        .padding(4)
                }
            }
            .overlay(alignment: .topTrailing) {
                if cell.isRare {
                    Image(systemName: "star.fill")
                        .font(.system(size: 8))
                        .foregroundStyle(Theme.gold)
                        .padding(4)
                }
            }
            .aspectRatio(1 / 1.08, contentMode: .fit)
            .contentShape(Rectangle())
        }
        .buttonStyle(SquarePressStyle())
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: isMarked)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(isMarked ? .isSelected : [])
        .accessibilityHint("Double-tap to open it larger")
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
        if isWinner { return Theme.goldSoft }
        if isMarked { return Theme.berrySoft }
        return Theme.paper
    }

    private var strokeColor: Color {
        if isWinner { return Theme.gold }
        if isMarked { return Theme.berry }
        return Theme.line
    }

    private var accessibilityText: String {
        var text = cell.isFree ? "Free square: \(cell.text)" : cell.text
        if cell.isRare { text += ", rare" }
        if cell.isMovieNod { text += ", holiday classic" }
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
