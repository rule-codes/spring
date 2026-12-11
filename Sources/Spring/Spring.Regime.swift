extension Spring {
    @frozen public enum Regime: Hashable, Sendable {
        case under
        case critical
        case over
    }
}
