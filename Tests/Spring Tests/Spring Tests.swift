import Foundation
import Spring
import Testing

enum `Spring Tests` {}

extension `Spring Tests` {
    fileprivate typealias State = Spring<Double>.State

    fileprivate static func springs() throws(Spring<Double>.Error) -> [Spring<Double>] {
        [
            try Spring(mass: 2, stiffness: 50, damping: 0),
            try Spring(mass: 2, stiffness: 50, damping: 3),
            try Spring(mass: 2, stiffness: 50, damping: 20),
            try Spring(mass: 2, stiffness: 50, damping: 45),
        ]
    }

    fileprivate static let starts: [State] = [
        .released,
        State(displacement: 0, velocity: 3),
        State(displacement: -0.7, velocity: 2.5),
        State(displacement: 1, velocity: -40),
    ]

    fileprivate static func close(_ first: State, _ second: State, within tolerance: Double) -> Bool {
        abs(first.displacement - second.displacement) <= tolerance && abs(first.velocity - second.velocity) <= tolerance
    }
}

extension `Spring Tests` {
    @Suite
    struct Description {
        @Test
        func `A spring has positive finite mass and stiffness and damping that is not negative`() throws {
            let spring = try Spring(mass: 2.0, stiffness: 50, damping: 3)
            #expect(spring.mass == 2 && spring.stiffness == 50 && spring.damping == 3)
            #expect(throws: Spring<Double>.Error.mass) { try Spring(mass: 0.0, stiffness: 1, damping: 1) }
            #expect(throws: Spring<Double>.Error.mass) { try Spring(mass: Double.infinity, stiffness: 1, damping: 1) }
            #expect(throws: Spring<Double>.Error.stiffness) { try Spring(mass: 1.0, stiffness: -1, damping: 1) }
            #expect(throws: Spring<Double>.Error.stiffness) { try Spring(mass: 1.0, stiffness: Double.nan, damping: 1) }
            #expect(throws: Spring<Double>.Error.damping) { try Spring(mass: 1.0, stiffness: 1, damping: -0.1) }
            #expect(throws: Spring<Double>.Error.damping) { try Spring(mass: 1.0, stiffness: 1, damping: Double.infinity) }
        }

        @Test
        func `Construction names the first of mass, stiffness and damping that fails`() {
            #expect(throws: Spring<Double>.Error.mass) { try Spring(mass: -1.0, stiffness: -1, damping: -1) }
            #expect(throws: Spring<Double>.Error.stiffness) { try Spring(mass: 1.0, stiffness: 0, damping: -1) }
            #expect(throws: Spring<Double>.Error.stiffness) { try Spring(frequency: Double.nan, ratio: Double.nan) }
            #expect(throws: Spring<Double>.Error.damping) { try Spring(frequency: 1.0, ratio: Double.infinity) }
        }

        @Test
        func `Frequency, ratio and regime follow from mass, stiffness and damping`() throws {
            let springs = try `Spring Tests`.springs()
            #expect(springs.map(\.regime) == [.under, .under, .critical, .over])
            #expect(springs.allSatisfy { $0.frequency == 5 })
            #expect(springs.map(\.ratio) == [0, 0.15, 1, 2.25])
        }

        @Test
        func `A spring built from frequency and ratio has unit mass and reports both back`() throws {
            let spring = try Spring(frequency: 8.0, ratio: 0.5)
            #expect(spring.mass == 1 && spring.stiffness == 64 && spring.damping == 8)
            #expect(spring.frequency == 8 && spring.ratio == 0.5)
            #expect(try Spring(frequency: 3.0, ratio: 1).regime == .critical)
            #expect(throws: Spring<Double>.Error.stiffness) { try Spring(frequency: 0.0, ratio: 1) }
            #expect(throws: Spring<Double>.Error.stiffness) { try Spring(frequency: 1e200, ratio: 1) }
            #expect(throws: Spring<Double>.Error.damping) { try Spring(frequency: 1.0, ratio: -1) }
        }
    }
}

extension `Spring Tests` {
    @Suite
    struct Motion {
        @Test
        func `At time zero the state is the initial state, exactly`() throws {
            for spring in try `Spring Tests`.springs() {
                for start in `Spring Tests`.starts {
                    #expect(spring.state(at: 0, from: start) == start)
                    #expect(spring.displacement(at: 0, from: start) == start.displacement)
                    #expect(spring.velocity(at: 0, from: start) == start.velocity)
                }
                #expect(spring.state(at: 0) == .released)
            }
        }

        @Test
        func `The state after t plus s is the state after s, started from the state after t`() throws {
            for spring in try `Spring Tests`.springs() {
                for start in `Spring Tests`.starts {
                    for (first, second) in [(0.1, 0.25), (0.75, 0.01), (0.3, 1.2), (1.5, -0.5)] {
                        let direct = spring.state(at: first + second, from: start)
                        let chained = spring.state(at: second, from: spring.state(at: first, from: start))
                        #expect(`Spring Tests`.close(direct, chained, within: 1e-11))
                    }
                }
            }
        }

        @Test
        func `The motion satisfies mass times acceleration plus damping times velocity plus stiffness times displacement equals zero`() throws {
            let step = 1e-5
            for spring in try `Spring Tests`.springs() {
                for start in `Spring Tests`.starts {
                    for time in [0.05, 0.4, 1.1] {
                        let state = spring.state(at: time, from: start)
                        let before = spring.state(at: time - step, from: start)
                        let after = spring.state(at: time + step, from: start)
                        let slope = (after.displacement - before.displacement) / (2 * step)
                        let acceleration = (after.velocity - before.velocity) / (2 * step)
                        #expect(abs(slope - state.velocity) < 1e-5)
                        let residual = spring.mass * acceleration + spring.damping * state.velocity + spring.stiffness * state.displacement
                        #expect(abs(residual) < 1e-4)
                    }
                }
            }
        }

        @Test
        func `An undamped spring released from one is the cosine of frequency times time`() throws {
            let spring = try Spring(mass: 2.0, stiffness: 50, damping: 0)
            for time in [0.1, 0.5, 2, 10] {
                let state = spring.state(at: time)
                #expect(abs(state.displacement - Foundation.cos(5 * time)) < 1e-12)
                #expect(abs(state.velocity + 5 * Foundation.sin(5 * time)) < 1e-11)
            }
        }

        @Test
        func `A critically damped spring released from one never crosses zero and an underdamped one does`() throws {
            let critical = try Spring(frequency: 6.0, ratio: 1)
            let under = try Spring(frequency: 6.0, ratio: 0.2)
            let times = (1...400).map { Double($0) / 100 }
            #expect(times.allSatisfy { critical.displacement(at: $0) > 0 })
            #expect(zip(times, times.dropFirst()).allSatisfy { critical.displacement(at: $0) > critical.displacement(at: $1) })
            #expect(times.contains { under.displacement(at: $0) < 0 })
            #expect(abs(critical.displacement(at: 0.5) - 4 * Foundation.exp(-3)) < 1e-15)
        }

        @Test
        func `The three formulas agree where the damping ratio is close to one`() throws {
            let critical = try Spring(frequency: 6.0, ratio: 1)
            let under = try Spring(frequency: 6.0, ratio: 1 - 1e-6)
            let over = try Spring(frequency: 6.0, ratio: 1 + 1e-6)
            #expect(under.regime == .under && over.regime == .over && critical.regime == .critical)
            for start in `Spring Tests`.starts {
                for time in [0.02, 0.3, 1.5] {
                    let state = critical.state(at: time, from: start)
                    #expect(`Spring Tests`.close(under.state(at: time, from: start), state, within: 1e-4))
                    #expect(`Spring Tests`.close(over.state(at: time, from: start), state, within: 1e-4))
                }
            }
        }

        @Test(arguments: [
            (mass: 0.1, stiffness: 1.9, damping: 0.8717797887081347), (mass: 5, stiffness: 23, damping: 21.447610589527216),
            (mass: 0.1, stiffness: 1.7, damping: 0.8246211251235323), (mass: 3, stiffness: 5, damping: 7.745966692414834),
        ])
        func `A spring one rounding away from critical damping moves like its neighbour`(mass: Double, stiffness: Double, damping: Double) throws {
            let spring = try Spring(mass: mass, stiffness: stiffness, damping: damping)
            let neighbour = try Spring(mass: mass, stiffness: stiffness, damping: damping * (1 + 1e-6))
            #expect(spring.regime != .critical)
            for start in `Spring Tests`.starts {
                for time in [0.02, 0.3, 1.5] {
                    #expect(`Spring Tests`.close(spring.state(at: time, from: start), neighbour.state(at: time, from: start), within: 1e-4))
                }
                let settled = try #require(spring.settling(within: 1e-3, from: start))
                #expect(settled > 0 && settled.isFinite)
                #expect((0...500).allSatisfy { abs(spring.displacement(at: settled + Double($0) / 100, from: start)) <= 1e-3 })
            }
        }

        @Test
        func `Energy never grows, and without damping it stays the same`() throws {
            let springs = try `Spring Tests`.springs()
            let times = (0...200).map { Double($0) / 50 }
            for start in `Spring Tests`.starts {
                for spring in springs.dropFirst() {
                    let energies = times.map { spring.energy(of: spring.state(at: $0, from: start)) }
                    #expect(zip(energies, energies.dropFirst()).allSatisfy { $1 <= $0 * (1 + 1e-12) })
                    #expect(energies[200] < energies[0] / 100)
                }
                let energies = times.map { springs[0].energy(of: springs[0].state(at: $0, from: start)) }
                #expect(energies.allSatisfy { abs($0 - energies[0]) <= energies[0] * 1e-12 })
            }
            #expect(springs[0].energy(of: .released) == 25)
            #expect(springs[0].energy(of: Spring<Double>.State(displacement: 0, velocity: 3)) == 9)
        }
    }
}

extension `Spring Tests` {
    @Suite
    struct Settling {
        @Test
        func `After the settling time the displacement stays within the tolerance`() throws {
            for spring in try `Spring Tests`.springs().dropFirst() {
                for start in `Spring Tests`.starts {
                    for tolerance in [0.1, 1e-3, 1e-6] {
                        let settled = try #require(spring.settling(within: tolerance, from: start))
                        #expect(settled >= 0 && settled.isFinite)
                        let later = (0...2000).map { settled + Double($0) / 250 }
                        #expect(later.allSatisfy { abs(spring.displacement(at: $0, from: start)) <= tolerance })
                    }
                }
            }
        }

        @Test
        func `A spring that starts within the tolerance and can only lose energy has settled at once`() throws {
            let spring = try Spring(frequency: 4.0, ratio: 0.5)
            #expect(spring.settling(within: 2) == 0)
            #expect(spring.settling(within: 0.5, from: Spring<Double>.State(displacement: 0, velocity: 0)) == 0)
            let undamped = try Spring(frequency: 4.0, ratio: 0)
            #expect(undamped.settling(within: 2) == 0)
        }

        @Test
        func `An undamped spring whose swing equals the tolerance has settled at once`() throws {
            #expect(try Spring(frequency: 4.0, ratio: 0).settling(within: 1) == 0)
        }

        @Test(arguments: [0, -0.5, -Double.infinity, Double.nan])
        func `A moving spring never settles within a tolerance that is not positive`(tolerance: Double) throws {
            for spring in try `Spring Tests`.springs() {
                #expect(spring.settling(within: tolerance) == nil)
            }
        }

        @Test
        func `A spring at rest is within a tolerance of zero and not within a negative one`() throws {
            let rest = Spring<Double>.State(displacement: 0, velocity: 0)
            for spring in try `Spring Tests`.springs() {
                #expect(spring.settling(within: 0, from: rest) == 0)
                #expect(spring.settling(within: -1, from: rest) == nil)
            }
        }

        @Test
        func `An undamped spring moving beyond the tolerance never settles`() throws {
            let spring = try Spring(frequency: 4.0, ratio: 0)
            #expect(spring.settling(within: 0.5) == nil)
            #expect(spring.settling(within: 0.5, from: Spring<Double>.State(displacement: 0, velocity: 4)) == nil)
        }

        @Test
        func `A stiffer or more heavily underdamped spring settles sooner`() throws {
            let soft = try #require(try Spring(frequency: 4.0, ratio: 0.3).settling(within: 1e-3))
            let stiff = try #require(try Spring(frequency: 8.0, ratio: 0.3).settling(within: 1e-3))
            let damped = try #require(try Spring(frequency: 4.0, ratio: 0.6).settling(within: 1e-3))
            #expect(stiff < soft && damped < soft)
            #expect(abs(stiff - soft / 2) < 1e-12)
        }
    }
}

extension `Spring Tests` {
    @Suite
    struct Step {
        @Test
        func `A step is the motion over its interval, for every regime and start`() throws {
            for spring in try `Spring Tests`.springs() {
                let step = spring.step(lasting: 0.013)
                for start in `Spring Tests`.starts {
                    #expect(`Spring Tests`.close(step(start), spring.state(at: 0.013, from: start), within: 1e-12))
                }
            }
        }

        @Test
        func `Steps one after another follow the motion`() throws {
            let spring = try Spring(mass: 2.0, stiffness: 50, damping: 3)
            let step = spring.step(lasting: 0.001)
            let end = (0..<1000).reduce(State.released) { state, _ in step(state) }
            #expect(`Spring Tests`.close(end, spring.state(at: 1), within: 1e-10))
        }

        @Test
        func `A steady force moves the rest position to force over stiffness`() throws {
            for spring in try `Spring Tests`.springs() {
                let step = spring.step(lasting: 0.02)
                let rest = State(displacement: 7.0 / spring.stiffness, velocity: 0)
                #expect(`Spring Tests`.close(step(rest, under: 7), rest, within: 1e-12))
                let shifted = State(displacement: 0.3 - 7.0 / spring.stiffness, velocity: -1.1)
                let free = spring.state(at: 0.02, from: shifted)
                let forced = step(State(displacement: 0.3, velocity: -1.1), under: 7)
                #expect(`Spring Tests`.close(forced, State(displacement: free.displacement + 7.0 / spring.stiffness, velocity: free.velocity), within: 1e-12))
            }
        }

        @Test
        func `A step of no time changes nothing`() throws {
            let spring = try Spring(mass: 2.0, stiffness: 50, damping: 3)
            #expect(spring.step(lasting: 0)(State(displacement: 0.4, velocity: -2), under: 9) == State(displacement: 0.4, velocity: -2))
        }
    }
}
