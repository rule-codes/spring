#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Spring
    import Testing

    extension Allocations {
        @Test
        func `Spring motion`() throws {
            let spring = try Spring<Double>(mass: 2, stiffness: 50, damping: 3)
            let state = Spring<Double>.State(displacement: 0.5, velocity: 1)
            let step = spring.step(lasting: 0.01)
            Self.record("Spring.state(at:from:)", expected: 0) { Benchmark.consume(spring.state(at: 0.25, from: state)) }
            Self.record("Spring.displacement(at:from:)", expected: 0) {
                Benchmark.consume(spring.displacement(at: 0.25, from: state))
            }
            Self.record("Spring.velocity(at:from:)", expected: 0) { Benchmark.consume(spring.velocity(at: 0.25, from: state)) }
            Self.record("Spring.settling(within:from:)", expected: 0) {
                Benchmark.consume(spring.settling(within: 0.001, from: state))
            }
            Self.record("Spring.step(lasting:)", expected: 0) { Benchmark.consume(spring.step(lasting: 0.01)) }
            Self.record("Spring.Step.callAsFunction(_:under:)", expected: 0) { Benchmark.consume(step(state, under: 0.5)) }
            Self.record("Spring.energy(of:)", expected: 0) { Benchmark.consume(spring.energy(of: state)) }
            Self.record("Spring.frequency", expected: 0) { Benchmark.consume(spring.frequency) }
            Self.record("Spring.ratio", expected: 0) { Benchmark.consume(spring.ratio) }
            Self.record("Spring.regime", expected: 0) { Benchmark.consume(spring.regime) }
        }
    }
#endif
