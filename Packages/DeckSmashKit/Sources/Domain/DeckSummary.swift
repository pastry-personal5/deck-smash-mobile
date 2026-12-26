/// Where one deck stands today, and when it has cards again.
public struct DeckSummary: Equatable, Sendable {
    public enum NextCards: Equatable, Sendable {
        case tomorrow(due: Int, new: Int)
        /// The first day after tomorrow.
        case later(StudyDay)
    }

    /// Whether the daily limit holds back new cards of this deck.
    public enum NewCards: Equatable, Sendable {
        case available, off
        case usedUp(Int)
    }

    public let numbers: StudyNumbers
    /// How many cards were graded today, each counted once.
    public let studied: Int
    /// Nothing if only new cards are left and the daily limit is 0.
    public let nextCards: NextCards?
    public let newCards: NewCards

    /// `cards` are all cards of the deck, in deck order.
    public init(
        _ cards: [DeckCard], at now: Moment, settings: Settings, studiedToday: StudiedToday,
        studiedTomorrow: StudiedToday
    ) {
        numbers =
            StudyQueue(cards, at: now, settings: settings, studied: studiedToday).numbers
        let days = StudyDay.counted(at: now)
        studied = cards.count { $0.schedule.map { days.contains($0.studied) } ?? false }

        let newPerDay = settings.newCardsPerDay
        if let new = cards.first(where: { $0.schedule == nil }) {
            let started = studiedToday.started(for: new.id.deck, settings.newCardsLimit)
            newCards =
                newPerDay == 0 ? .off : started < newPerDay ? .available : .usedUp(newPerDay)
        } else {
            newCards = .available
        }

        // The same rules as today, one day later.
        let tomorrow = StudyQueue(
            cards, at: now.nextDay, settings: settings, studied: studiedTomorrow
        ).numbers
        let due = tomorrow.due + tomorrow.learning
        if due + tomorrow.new > 0 {
            nextCards = .tomorrow(due: due, new: tomorrow.new)
        } else {
            let earliest = StudyDay(now).advanced(by: 2)
            nextCards = cards.compactMap { card -> StudyDay? in
                switch card.schedule?.state {
                case .review(let day): max(day, earliest)
                case .learning(let until):
                    max(StudyDay(Moment(time: until, offset: now.offset)), earliest)
                case nil: newPerDay > 0 ? earliest : nil
                }
            }.min().map(NextCards.later)
        }
    }
}

extension Moment {
    /// The same time on the next study day.
    public var nextDay: Moment { Moment(time: time + 86_400_000, offset: offset) }
}
