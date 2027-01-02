import Foundation

/// Classic Leitner spaced repetition: boxes 1–5 with growing intervals.
/// "Got it" promotes a card one box; "Not yet" sends it back to box 1.
enum Leitner {
    static let maxBox = 5

    /// Days until a card in `box` is due again after a correct answer.
    static func intervalDays(forBox box: Int) -> Int {
        switch box {
        case 1: return 1
        case 2: return 2
        case 3: return 4
        case 4: return 7
        default: return 14   // box 5 and beyond
        }
    }

    /// Apply a grade to a card, updating its box, due date and stats.
    static func grade(_ card: inout Card, correct: Bool, now: Date = Date()) {
        card.timesSeen += 1
        card.lastReviewedAt = now
        if correct {
            card.timesCorrect += 1
            card.box = min(card.box + 1, maxBox)
        } else {
            card.box = 1
        }
        let days = intervalDays(forBox: card.box)
        // Due dates are whole days: a card due on a given date is playable
        // from the start of that day, not from the time it was graded.
        let targetDay = Calendar.current.date(byAdding: .day, value: days, to: now) ?? now
        card.dueDate = Calendar.current.startOfDay(for: targetDay)
    }
}
