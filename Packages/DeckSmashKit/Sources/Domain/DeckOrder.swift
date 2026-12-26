extension Deck {
    /// By the numbers in the names, then by the names, so that `unit11` comes before `unit-31`.
    public static func isOrdered(_ left: String, before right: String) -> Bool {
        let (leftNumbers, rightNumbers) = (numbers(in: left), numbers(in: right))
        if leftNumbers == rightNumbers { return left < right }
        return leftNumbers.lexicographicallyPrecedes(rightNumbers) {
            ($0.count, $0) < ($1.count, $1)
        }
    }

    /// As digits without leading zeros, because a number in a name can be too long for an `Int`.
    private static func numbers(in name: String) -> [Substring] {
        name.matches(of: /[0-9]+/).map { $0.output.drop { $0 == "0" } }
    }
}
