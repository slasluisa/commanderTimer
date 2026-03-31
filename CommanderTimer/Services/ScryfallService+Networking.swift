import Foundation

private enum ScryfallFetchDecision<T> {
    case success(T)
    case retry
}

extension ScryfallService {
    func fetchList(path: String, queryItems: [URLQueryItem]) async throws -> [ScryfallCard] {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.scryfall.com"
        components.path = path
        components.queryItems = queryItems

        let url = try validatedURL(from: components)
        let response: ScryfallListResponse = try await fetch(url: url)
        return response.data
    }

    func fetch<T: Decodable>(url: URL) async throws -> T {
        let maxAttempts = 3
        var delayNanoseconds: UInt64 = 300_000_000

        for attempt in 1...maxAttempts {
            let decision = try await requestData(url: url, attempt: attempt, maxAttempts: maxAttempts)
            switch decision {
            case .success(let data):
                return try decode(T.self, from: data)
            case .retry:
                try await Task.sleep(nanoseconds: delayNanoseconds)
                delayNanoseconds *= 2
            }
        }

        throw ScryfallServiceError.requestFailed
    }

    private func requestData(
        url: URL,
        attempt: Int,
        maxAttempts: Int
    ) async throws -> ScryfallFetchDecision<Data> {
        try Task.checkCancellation()

        do {
            var request = URLRequest(url: url)
            request.timeoutInterval = 15

            let (data, response) = try await session.data(for: request)
            try Task.checkCancellation()
            return try validate(response: response, data: data, attempt: attempt, maxAttempts: maxAttempts)
        } catch is CancellationError {
            throw CancellationError()
        } catch let urlError as URLError {
            return try retryDecision(for: urlError, attempt: attempt, maxAttempts: maxAttempts)
        } catch let serviceError as ScryfallServiceError {
            throw serviceError
        } catch {
            throw ScryfallServiceError.requestFailed
        }
    }

    private func validate(
        response: URLResponse,
        data: Data,
        attempt: Int,
        maxAttempts: Int
    ) throws -> ScryfallFetchDecision<Data> {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw ScryfallServiceError.invalidResponse
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            if shouldRetry(statusCode: httpResponse.statusCode, attempt: attempt, maxAttempts: maxAttempts) {
                return .retry
            }
            throw ScryfallServiceError.httpStatus(httpResponse.statusCode)
        }

        return .success(data)
    }

    private func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        do {
            return try decoder.decode(type, from: data)
        } catch {
            throw ScryfallServiceError.decoding
        }
    }

    private func shouldRetry(statusCode: Int, attempt: Int, maxAttempts: Int) -> Bool {
        attempt < maxAttempts && (500...599).contains(statusCode)
    }

    private func retryDecision(
        for urlError: URLError,
        attempt: Int,
        maxAttempts: Int
    ) throws -> ScryfallFetchDecision<Data> {
        if urlError.code == .notConnectedToInternet {
            throw ScryfallServiceError.offline
        }
        if urlError.code == .timedOut {
            if attempt < maxAttempts {
                return .retry
            }
            throw ScryfallServiceError.timedOut
        }

        guard attempt < maxAttempts else {
            throw ScryfallServiceError.requestFailed
        }
        switch urlError.code {
        case .networkConnectionLost, .cannotConnectToHost, .cannotFindHost, .dnsLookupFailed, .resourceUnavailable:
            return .retry
        default:
            throw ScryfallServiceError.requestFailed
        }
    }

    func validatedURL(from components: URLComponents) throws -> URL {
        guard let url = components.url else {
            throw ScryfallServiceError.invalidURL
        }
        return url
    }
}
