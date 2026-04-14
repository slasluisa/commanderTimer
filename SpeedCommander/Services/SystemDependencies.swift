import Combine
import Foundation

// MARK: - DateProviding

protocol DateProviding {
    func now() -> Date
}

// MARK: - Randomizing

protocol Randomizing {
    func int(in range: ClosedRange<Int>) -> Int
    func bool() -> Bool
    func element<T>(from values: [T]) -> T?
}

// MARK: - SystemDateProvider

struct SystemDateProvider: DateProviding {
    func now() -> Date {
        Date()
    }
}

// MARK: - SystemRandomizer

struct SystemRandomizer: Randomizing {
    func int(in range: ClosedRange<Int>) -> Int {
        Int.random(in: range)
    }

    func bool() -> Bool {
        Bool.random()
    }

    func element<T>(from values: [T]) -> T? {
        values.randomElement()
    }
}

// MARK: - ClockTicker

@MainActor
final class ClockTicker: ObservableObject {
    @Published private(set) var now: Date

    private var cancellable: AnyCancellable?

    init(startImmediately: Bool = true, initialDate: Date = .now) {
        now = initialDate
        if startImmediately {
            start()
        }
    }

    func start() {
        guard cancellable == nil else { return }
        cancellable = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] value in
                self?.now = value
            }
    }

    func stop() {
        cancellable?.cancel()
        cancellable = nil
    }
}
