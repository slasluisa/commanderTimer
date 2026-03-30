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
