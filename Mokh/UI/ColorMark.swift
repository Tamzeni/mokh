import SwiftUI

/// One small sign per stimulus colour, shown only while the system setting Differentiate Without Color is on.
/// Used wherever colour alone decides the answer. The signs are bare strokes: none of them looks like a stimulus
/// shape, and none reads as right or wrong.
struct ColorMark: View {
    /// In the order of `Theme.palette`: red, blue, yellow, green, purple, orange.
    static let symbols = ["plus", "equal", "line.diagonal", "chevron.up", "asterisk", "number"]

    let color: Int
    let size: CGFloat
    @Environment(\.accessibilityDifferentiateWithoutColor) private var on

    var body: some View {
        if on || Launch.colorMarks {
            Image(systemName: Self.symbols[color % Self.symbols.count])
                .font(.system(size: size * 0.6, weight: .black))
                .foregroundStyle(.white)
                .frame(width: size, height: size)
                .background(.black.opacity(0.7), in: Circle())
                .accessibilityHidden(true)
        }
    }
}

extension View {
    /// Puts the sign of colour `i` in the middle of a shape drawn at font size `size`.
    func colorMark(_ i: Int, on size: CGFloat) -> some View {
        overlay { ColorMark(color: i, size: size * 0.44) }
    }
}
