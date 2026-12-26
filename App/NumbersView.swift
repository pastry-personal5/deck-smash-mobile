import Domain
import SwiftUI

extension Color {
    /// As 0xRRGGBB.
    init(light: Int, dark: Int) {
        self.init(
            uiColor: UIColor { traits in
                let hex = traits.userInterfaceStyle == .dark ? dark : light
                let part = { (shift: Int) in CGFloat((hex >> shift) & 0xFF) / 255 }
                return UIColor(red: part(16), green: part(8), blue: part(0), alpha: 1)
            })
    }
}

/// The three numbers, always in this order. Their colours reach a contrast of 4.5 to 1, which the
/// standard ones do not.
extension StudyNumbers {
    var total: Int { new + learning + due }

    fileprivate struct Part: Identifiable {
        let name: String
        let value: Int
        let colour: Color
        var id: String { name }
    }

    fileprivate var parts: [Part] {
        [
            part("New", new, Color(light: 0x0062CC, dark: 0x4DA3FF)),
            part("Learning", learning, Color(light: 0xC9211E, dark: 0xFF6961)),
            part("Due", due, Color(light: 0x1A7F37, dark: 0x30D158)),
        ]
    }

    private func part(_ name: String, _ value: Int, _ colour: Color) -> Part {
        Part(name: name, value: value, colour: value == 0 ? .zero : colour)
    }
}

extension Color {
    /// Also for headings, because the standard grey is too pale for small text.
    static let zero = Color(light: 0x6C6C70, dark: 0x98989D)
}

/// One row of a table. Without numbers, its headings.
struct NumberColumns: View {
    /// Larger columns would leave too little room for the name of a deck.
    static let largestText = DynamicTypeSize.xLarge

    let numbers: StudyNumbers?
    @ScaledMetric(relativeTo: .caption2) private var width = 36.0
    /// For the longest heading.
    @ScaledMetric(relativeTo: .caption2) private var learningWidth = 50.0

    var body: some View {
        HStack(spacing: 4) {
            ForEach((numbers ?? StudyNumbers(new: 0, learning: 0, due: 0)).parts) { part in
                Group {
                    if numbers == nil {
                        Text(part.name).fixedSize()
                    } else {
                        Text(part.value, format: .number)
                            .font(.subheadline.monospacedDigit())
                            .fontWeight(part.value == 0 ? .regular : .semibold)
                            .foregroundStyle(part.colour)
                            .minimumScaleFactor(0.7)
                    }
                }
                .frame(width: part.name == "Learning" ? learningWidth : width)
            }
        }
        .lineLimit(1)
    }
}

/// Each number with its name, one below the other.
struct LabelledNumbers: View {
    let numbers: StudyNumbers

    var body: some View {
        VStack(alignment: .leading) {
            ForEach(numbers.parts) { part in
                Text("\(part.name): \(part.value)").foregroundStyle(part.colour)
            }
        }
        .font(.caption2)
    }
}

/// The numbers of one deck on a screen of its own.
struct NumbersTable: View {
    let numbers: StudyNumbers

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 8) {
            ForEach(numbers.parts) { part in
                GridRow {
                    Text("\(part.name):")
                    Text(part.value, format: .number)
                        .fontWeight(part.value == 0 ? .regular : .semibold)
                        .monospacedDigit()
                        .gridColumnAlignment(.trailing)
                }
                .foregroundStyle(part.colour)
            }
        }
        .font(.title3)
    }
}

/// `20 + 0 + 33`
struct NumbersSum: View {
    let numbers: StudyNumbers

    var body: some View {
        HStack(spacing: 4) {
            ForEach(numbers.parts) { part in
                if part.id != numbers.parts.first?.id { Text("+").foregroundStyle(Color.zero) }
                Text(part.value, format: .number).foregroundStyle(part.colour)
            }
        }
        .font(.caption2.monospacedDigit())
    }
}
