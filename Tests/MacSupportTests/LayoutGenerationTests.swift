import XCTest
import GamepadCore
@testable import MacSupport

final class LayoutGenerationTests: XCTestCase {
    func testGenerationUsesAuthenticatedIdempotentPutAndCanonicalDocument() async throws {
        var api = try MarketplaceAPI(baseURL: "https://example.com")
        api.token = { "test-access-token" }
        let id = UUID()
        let document = LayoutDocument.starter(name: "Farming", style: .xbox, input: .gamepad)
        api.send = { request in
            XCTAssertEqual(request.httpMethod, "PUT")
            XCTAssertEqual(request.url?.path, "/v1/me/generations/\(id.uuidString)")
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer test-access-token")
            let body = try JSONSerialization.jsonObject(with: XCTUnwrap(request.httpBody)) as! [String: Any]
            XCTAssertEqual(body["prompt"] as? String, "Farming controls")
            XCTAssertEqual(try LayoutDocument.decode(JSONSerialization.data(withJSONObject: body["document"]!)), document)
            return (Data("{\"id\":\"\(id)\",\"status\":\"queued\",\"document\":null,\"error\":null}".utf8), 202)
        }
        let job = try await api.generate(id: id, prompt: "Farming controls", document: document)
        XCTAssertEqual(job.status, "queued")
    }

    func testGenerationAvailabilityDoesNotRequireSignIn() async throws {
        var api = try MarketplaceAPI(baseURL: "https://example.com")
        api.token = { XCTFail("Capability checks must remain anonymous"); return "" }
        api.send = { request in
            XCTAssertNil(request.value(forHTTPHeaderField: "Authorization"))
            return (Data("{\"enabled\":false}".utf8), 200)
        }
        let available = try await api.generationAvailable()
        XCTAssertFalse(available)
    }
}
