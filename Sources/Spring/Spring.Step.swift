extension Spring {
    @frozen public struct Step {
        public let interval: Scalar
        @usableFromInline let kept: State
        @usableFromInline let kicked: State
        @usableFromInline let pushed: State

        @usableFromInline
        init(interval: Scalar, kept: State, kicked: State, pushed: State) {
            self.interval = interval
            self.kept = kept
            self.kicked = kicked
            self.pushed = pushed
        }
    }
}

extension Spring.Step: Equatable {}
extension Spring.Step: Hashable {}
extension Spring.Step: Sendable where Scalar: Sendable {}

extension Spring where Scalar: Exponential.`Protocol` & Trigonometry.Circular {
    public func step(lasting interval: Scalar) -> Step {
        let released = State.released
        let kept = state(at: interval, from: released)
        let kicked = state(at: interval, from: State(displacement: 0, velocity: 1))
        return Step(
            interval: interval,
            kept: kept,
            kicked: kicked,
            pushed: State(displacement: (released.displacement - kept.displacement) / stiffness, velocity: -kept.velocity / stiffness)
        )
    }
}

extension Spring.Step {
    @inlinable
    public func callAsFunction(_ state: Spring.State, under force: Scalar = 0) -> Spring.State {
        Spring.State(
            displacement: kept.displacement * state.displacement + kicked.displacement * state.velocity + pushed.displacement * force,
            velocity: kept.velocity * state.displacement + kicked.velocity * state.velocity + pushed.velocity * force
        )
    }
}
