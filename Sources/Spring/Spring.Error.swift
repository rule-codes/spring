extension Spring {
    @frozen public enum Error: Swift::Error, Equatable {
        case mass
        case stiffness
        case damping
    }
}
