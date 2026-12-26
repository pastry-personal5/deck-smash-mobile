import Domain

public protocol Scheduler: Sendable {
    /// The schedule after these reviews of one card, given in time order. Nothing without any.
    func schedule(_ reviews: [Review]) throws -> Schedule?
}
