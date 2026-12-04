import Foundation
@testable import GloseCore
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

let sample = "Can you take a stab at the onboarding flow?"

/// Answers after `delay`, so a test decides who answers first.
struct FakeTranslator: Translator {
    var answer: Result<String, GlossFailure> = .success("Tu peux essayer ?")
    var delay: Duration = .zero

    func translate(_: String) async throws(GlossFailure) -> String {
        try? await Task.sleep(for: delay)
        return try answer.get()
    }
}

struct FakeExplainer: Explainer {
    var answer: Result<Gloss, GlossFailure> = .success(Gloss(translation: "Tu peux t'y attaquer ?"))
    var delay: Duration = .zero

    func explain(_: String) async throws(GlossFailure) -> Gloss {
        try? await Task.sleep(for: delay)
        return try answer.get()
    }
}

/// Answers every call with one fixture, and keeps the requests it got.
final class FakeTransport: HTTPTransport, @unchecked Sendable {
    private let lock = NSLock()
    private var sent: [URLRequest] = []
    private let answer: Result<(body: Data, status: Int), URLError>

    init(fixture: String, status: Int = 200) throws {
        answer = try .success((Fixture.data(fixture), status))
    }

    init(failing code: URLError.Code) {
        answer = .failure(URLError(code))
    }

    var requests: [URLRequest] { lock.withLock { sent } }

    func send(_ request: URLRequest) async throws -> (body: Data, status: Int) {
        lock.withLock { sent.append(request) }
        return try answer.get()
    }
}

/// A provider's answer, as a file of `Fixtures/`. The three there today are written by hand in the shape OpenRouter's
/// and Ollama's documentation give (no key was at hand): replace each with a recorded answer when one is.
enum Fixture {
    struct Missing: Error {}

    static func data(_ name: String) throws -> Data {
        guard let url = Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures") else { throw Missing() }
        return try Data(contentsOf: url)
    }
}

/// Costs told by the provider's explainer, kept for the test to read.
final class Costs: @unchecked Sendable {
    private let lock = NSLock()
    private var told: [Double] = []

    var all: [Double] { lock.withLock { told } }

    func add(_ cost: Double) {
        lock.withLock { told.append(cost) }
    }
}

func collect(_ steps: AsyncStream<GlossStep>) async -> [GlossStep] {
    var all: [GlossStep] = []
    for await step in steps { all.append(step) }
    return all
}
