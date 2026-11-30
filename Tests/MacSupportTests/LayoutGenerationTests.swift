import XCTest
import GamepadCore
@testable import MacSupport

final class LayoutGenerationTests: XCTestCase {
    func testMismatchFeedbackIsOffByDefaultAndDecisionSurvivesRetry() throws {
        let defaultData = try JSONEncoder().encode(LayoutGenerationDecision())
        let defaults = try XCTUnwrap(JSONSerialization.jsonObject(with: defaultData) as? [String: Any])
        XCTAssertNil(defaults["share_feedback"])
        let consent = LayoutGenerationDecision(shareFeedback: true)
        let encoded = try JSONEncoder().encode(consent)
        XCTAssertEqual(try JSONDecoder().decode(LayoutGenerationDecision.self, from: encoded), consent)
        XCTAssertEqual((try JSONSerialization.jsonObject(with: encoded) as? [String: Any])?["share_feedback"] as? Bool, true)
    }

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
            XCTAssertEqual(request.cachePolicy, .reloadIgnoringLocalCacheData)
            XCTAssertEqual(request.value(forHTTPHeaderField: "Cache-Control"), "no-cache")
            return (Data("{\"enabled\":false}".utf8), 200)
        }
        let available = try await api.generationAvailable()
        XCTAssertFalse(available)
    }
}

extension LayoutGenerationTests {
    private var candidateJSON: String { #"{"layout_id":"a98ad6fc-859a-4c39-8bd3-0a800706b693","revision":3,"digest":"abcd","title":"Farm controls"}"# }
    func testMarketplaceResponseAndAuthenticatedDecisionPayloads() async throws {
        var api = try MarketplaceAPI(baseURL: "https://example.com")
        api.token = { "token" }
        let id = UUID()
        let response = Data((#"{"id":"job","status":"marketplace","document":null,"error":null,"result_source":null,"candidates":["# + candidateJSON + #"],"intent":{"game_name":"Stardew Valley","scenario":"Fishing","requested_features":["fishing","movement"]}}"#).utf8)
        api.send = { request in
            XCTAssertEqual(request.httpMethod, "GET")
            return (response, 200)
        }
        let job = try await api.generation(id: id)
        XCTAssertEqual(job.status, "marketplace")
        XCTAssertEqual(job.intent?.scenario, "Fishing")
        let candidate = try XCTUnwrap(job.candidates?.first)
        for choice in [LayoutGenerationDecision(candidate: candidate), LayoutGenerationDecision()] {
            api.send = { request in
                XCTAssertEqual(request.httpMethod, "POST")
                XCTAssertEqual(request.url?.path, "/v1/me/generations/\(id.uuidString)/decision")
                XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer token")
                let decoded = try JSONDecoder().decode(LayoutGenerationDecision.self, from: XCTUnwrap(request.httpBody))
                XCTAssertEqual(decoded, choice)
                let body = try JSONSerialization.jsonObject(with: request.httpBody!) as! [String: Any]
                if choice.action == "choose" {
                    XCTAssertEqual(body["layout_id"] as? String, candidate.layout_id)
                    XCTAssertEqual(body["revision"] as? Int, 3)
                    XCTAssertEqual(body["digest"] as? String, "abcd")
                } else { XCTAssertEqual(Set(body.keys), ["action"]) }
                return (Data(#"{"id":"job","status":"queued","document":null,"error":null}"#.utf8), 202)
            }
            let result = try await api.decideGeneration(id: id, decision: choice)
            XCTAssertEqual(result.status, "queued")
        }
    }
    func testDurableChoiceAndLegacyRequestDecode() throws {
        let candidate = try JSONDecoder().decode(LayoutGenerationCandidate.self, from: Data(candidateJSON.utf8))
        let request = PendingLayoutGeneration(layout: LocalLayout(name: "Starter", style: .xbox), requestID: UUID(), prompt: "Fish", endpoint: "https://example.com", identity: MarketplaceIdentity(issuer: "issuer", subject: "owner"), decision: LayoutGenerationDecision(candidate: candidate))
        let data = try JSONEncoder().encode(request)
        let restored = try JSONDecoder().decode(PendingLayoutGeneration.self, from: data)
        XCTAssertEqual(restored.requestID, request.requestID)
        XCTAssertEqual(restored.layout, request.layout)
        XCTAssertEqual(restored.identity, request.identity)
        XCTAssertEqual(restored.endpoint, request.endpoint)
        XCTAssertEqual(restored.decision, request.decision)
        XCTAssertEqual(restored.decision?.provenance?.publicationID, candidate.layout_id)
        var legacy = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        legacy.removeValue(forKey: "decision")
        XCTAssertNil(try JSONDecoder().decode(PendingLayoutGeneration.self, from: JSONSerialization.data(withJSONObject: legacy)).decision)
    }
    func testPreviewDoesNotChooseOrImportAndFailuresRetainStatus() async throws {
        let candidate = try JSONDecoder().decode(LayoutGenerationCandidate.self, from: Data(candidateJSON.utf8))
        var api = try MarketplaceAPI(baseURL: "https://example.com")
        api.token = { "token" }
        let document = LayoutDocument.starter(name: "Preview", style: .xbox, input: .gamepad)
        api.send = { request in
            XCTAssertEqual(request.httpMethod, "GET")
            XCTAssertEqual(request.url?.path, "/v1/layouts/\(candidate.layout_id)/revisions/3/download")
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer token")
            return (try document.validatedData(), 200)
        }
        let preview = try await api.inspectGenerationCandidate(candidate)
        XCTAssertEqual(preview.document, document)
        XCTAssertEqual(preview.provenance?.revisionID, "3")
        for code in [409, 410] {
            api.send = { _ in (Data(), code) }
            do { _ = try await api.decideGeneration(id: UUID(), decision: LayoutGenerationDecision(candidate: candidate)); XCTFail() }
            catch { XCTAssertEqual((error as? MarketplaceAuthError)?.statusCode, code) }
        }
        api.send = { _ in (Data(), 404) }
        do { _ = try await api.generation(id: UUID()); XCTFail("Non-owner response must fail") } catch {}
    }
    func testCapabilitiesRequireSupportedChoiceContractAndDecodeResultSource() async throws {
        var api = try MarketplaceAPI(baseURL: "https://example.com")
        for (body, expected) in [
            (#"{"enabled":true,"contract_version":2,"marketplace_choices":true}"#, true),
            (#"{"enabled":true,"contract_version":3,"marketplace_choices":true}"#, false),
            (#"{"enabled":true}"#, false)] {
            api.send = { _ in (Data(body.utf8), 200) }
            let available = try await api.generationAvailable()
            XCTAssertEqual(available, expected)
        }
        let result = try JSONDecoder().decode(LayoutGeneration.self, from: Data(#"{"id":"job","status":"succeeded","document":null,"error":null,"result_source":"marketplace","candidates":[]}"#.utf8))
        XCTAssertEqual(result.result_source, "marketplace")
    }
}

extension LayoutGenerationTests {
    func testGenerationLimitExplainsRetryAndActiveChoice() async throws {
        for response in [
            #"{"detail":{"code":"generation_allowance","message":"Your generation allowance is used up.","retry_at":"2026-12-02T12:00:00+00:00"}}"#,
            #"{"detail":{"code":"generation_active","message":"Finish your existing layout request or marketplace choice before starting another."}}"#
        ] {
            var api = try MarketplaceAPI(baseURL: "https://example.com")
            api.token = { "test" }
            api.send = { _ in (Data(response.utf8), 429) }
            do { _ = try await api.request("v1/me/generations/test"); XCTFail("Expected limit") }
            catch {
                XCTAssertFalse(error.localizedDescription.contains("Too many requests"))
                XCTAssertTrue(error.localizedDescription.contains(response.contains("retry_at") ? "Try again after" : "marketplace choice"))
            }
        }
    }
}

extension LayoutGenerationTests {
    func testSetupAndCreationGateAcrossAuthenticationAndServiceStates() {
        for signedIn in [false, true] {
            for available in [false, true] {
                for checking in [false, true] {
                    var gate = LayoutCreationGate()
                    gate.signedIn = signedIn; gate.serviceAvailable = available; gate.checkingService = checking
                    XCTAssertEqual(gate.setupDestination("AI assist"), .ai)
                    XCTAssertEqual(gate.setupDestination("Marketplace"), .marketplace)
                    XCTAssertEqual(gate.setupDestination("Build manually"), .manual)
                    XCTAssertNil(gate.setupDestination(nil))
                    XCTAssertEqual(gate.entryAction, signedIn ? .describe : .signIn)
                    XCTAssertEqual(gate.canCreate(name: "Test", prompt: "Fishing", useAI: true), signedIn && available && !checking)
                    XCTAssertTrue(gate.canCreate(name: "Manual", prompt: "", useAI: false))
                    gate.checkingSession = true
                    XCTAssertFalse(gate.canCreate(name: "Test", prompt: "Fishing", useAI: true))
                }
            }
        }
        var gate = LayoutCreationGate(); gate.signedIn = true; gate.serviceAvailable = true
        XCTAssertFalse(gate.canCreate(name: " ", prompt: "Fishing", useAI: true))
        XCTAssertFalse(gate.canCreate(name: "Test", prompt: " ", useAI: true))
        XCTAssertFalse(gate.canCreate(name: "Test", prompt: String(repeating: "x", count: 2001), useAI: true))
        gate.busy = true
        XCTAssertFalse(gate.canCreate(name: "Test", prompt: "Fishing", useAI: true))
    }
    func testCapabilityOfflineRetryAndExplicitRegionalError() async throws {
        var api = try MarketplaceAPI(baseURL: "https://example.com")
        api.send = { _ in throw URLError(.notConnectedToInternet) }
        do { _ = try await api.generationAvailable(); XCTFail() } catch {}
        api.send = { request in
            XCTAssertEqual(request.cachePolicy, .reloadIgnoringLocalCacheData)
            return (Data(#"{"enabled":true,"contract_version":2,"marketplace_choices":true}"#.utf8), 200)
        }
        let available = try await api.generationAvailable(); XCTAssertTrue(available)
        api.token = { "test" }
        api.send = { _ in (Data(#"{"detail":{"code":"ai_region_unavailable","message":"AI is unavailable in this region."}}"#.utf8), 403) }
        do { _ = try await api.generation(id: UUID()); XCTFail() }
        catch { XCTAssertEqual(error.localizedDescription, "AI is unavailable in this region.") }
    }
}
