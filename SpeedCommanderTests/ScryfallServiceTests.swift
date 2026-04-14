import XCTest

@testable import SpeedCommander

private final class MockURLProtocol: URLProtocol {
    enum Response {
        case http(statusCode: Int, data: Data)
        case failure(URLError)
    }

    private static let stateQueue = DispatchQueue(label: "MockURLProtocol.state")
    nonisolated(unsafe) private static var responses: [Response] = []
    nonisolated(unsafe) private static var requestCount = 0
    nonisolated(unsafe) private static var capturedURLs: [URL] = []

    static func configure(responses: [Response]) {
        stateQueue.sync {
            self.responses = responses
            requestCount = 0
            capturedURLs = []
        }
    }

    static func capturedRequestURLs() -> [URL] {
        stateQueue.sync { capturedURLs }
    }

    static func consumedRequestCount() -> Int {
        stateQueue.sync { requestCount }
    }

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        let response = Self.stateQueue.sync { () -> Response in
            Self.requestCount += 1
            if let url = request.url {
                Self.capturedURLs.append(url)
            }
            return Self.responses.removeFirst()
        }

        switch response {
        case .http(let statusCode, let data):
            let url = request.url ?? URL(string: "https://api.scryfall.com")!
            let httpResponse = HTTPURLResponse(
                url: url,
                statusCode: statusCode,
                httpVersion: nil,
                headerFields: nil
            )!
            client?.urlProtocol(self, didReceive: httpResponse, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        case .failure(let error):
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

final class ScryfallServiceTests: XCTestCase {

    func testScryfallServiceRetriesTransientServerFailures() async throws {
        MockURLProtocol.configure(
            responses: [
                .http(statusCode: 500, data: Data("{\"details\":\"temporary\"}".utf8)),
                .http(statusCode: 502, data: Data("{\"details\":\"temporary\"}".utf8)),
                .http(statusCode: 200, data: makeListResponseData()),
            ]
        )
        let service = ScryfallService(session: makeStubSession())

        let cards = try await service.searchCards(query: "Sol Ring")

        XCTAssertEqual(cards.map(\.name), ["Sol Ring"])
        XCTAssertEqual(MockURLProtocol.consumedRequestCount(), 3)
    }

    func testScryfallServiceThrowsOfflineWithoutRetry() async throws {
        MockURLProtocol.configure(
            responses: [
                .failure(URLError(.notConnectedToInternet))
            ]
        )
        let service = ScryfallService(session: makeStubSession())

        do {
            _ = try await service.searchCards(query: "Sol Ring")
            XCTFail("Expected offline error.")
        } catch let error as ScryfallServiceError {
            guard case .offline = error else {
                return XCTFail("Expected offline error, got \(error).")
            }
        }

        XCTAssertEqual(MockURLProtocol.consumedRequestCount(), 1)
    }

    func testScryfallServiceThrowsTimedOutAfterRetryBudget() async throws {
        MockURLProtocol.configure(
            responses: [
                .failure(URLError(.timedOut)),
                .failure(URLError(.timedOut)),
                .failure(URLError(.timedOut)),
            ]
        )
        let service = ScryfallService(session: makeStubSession())

        do {
            _ = try await service.searchCards(query: "Sol Ring")
            XCTFail("Expected timeout error.")
        } catch let error as ScryfallServiceError {
            guard case .timedOut = error else {
                return XCTFail("Expected timedOut error, got \(error).")
            }
        }

        XCTAssertEqual(MockURLProtocol.consumedRequestCount(), 3)
    }

    func testScryfallServiceThrowsDecodingForMalformedResponse() async throws {
        MockURLProtocol.configure(
            responses: [
                .http(statusCode: 200, data: Data("{\"data\": [".utf8))
            ]
        )
        let service = ScryfallService(session: makeStubSession())

        do {
            _ = try await service.searchCards(query: "Sol Ring")
            XCTFail("Expected decoding error.")
        } catch let error as ScryfallServiceError {
            guard case .decoding = error else {
                return XCTFail("Expected decoding error, got \(error).")
            }
        }
    }

    func testScryfallServiceOnlyMakesHTTPSRequests() async throws {
        MockURLProtocol.configure(
            responses: [
                .http(statusCode: 200, data: makeListResponseData())
            ]
        )
        let service = ScryfallService(session: makeStubSession())

        _ = try await service.searchCards(query: "Sol Ring")

        let urls = MockURLProtocol.capturedRequestURLs()
        XCTAssertFalse(urls.isEmpty)
        for url in urls {
            XCTAssertEqual(url.scheme, "https", "All Scryfall requests must use HTTPS, got: \(url)")
        }
    }

    private func makeStubSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MockURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    private func makeListResponseData() -> Data {
        Data(
            """
            {"data":[{"id":"sol-ring","name":"Sol Ring","set_name":"Commander Collection","collector_number":"1","type_line":"Artifact","oracle_text":"{T}: Add {C}{C}.","prices":{"usd":"1.00","usd_foil":null,"eur":null},"legalities":{"commander":"legal"},"image_uris":null,"card_faces":null,"prints_search_uri":"stub://printings/sol-ring","rarity":"rare"}]}
            """.utf8
        )
    }
}
