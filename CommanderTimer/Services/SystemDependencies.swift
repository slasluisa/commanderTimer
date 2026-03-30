import Foundation

protocol DateProviding {
    func now() -> Date
}

protocol Randomizing {
    func int(in range: ClosedRange<Int>) -> Int
    func bool() -> Bool
    func element<T>(from values: [T]) -> T?
}

struct SystemDateProvider: DateProviding {
    func now() -> Date {
        Date()
    }
}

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
