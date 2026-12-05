import GloseCore
import Testing
@testable import Glose

@MainActor
struct PanelModelTests {
    @Test func keepsTheGlossTheEngineGave() async {
        let model = PanelModel(passage: Sample.passage, engine: Sample.engine())
        await model.run()
        #expect(model.state.gloss == Sample.gloss)
        #expect(model.state.isFinished)
        #expect(model.state.failure == nil)
    }

    @Test func keepsApplesTranslationAndTheFailureWhenTheExplainerFails() async {
        let model = PanelModel(passage: Sample.passage, engine: Sample.engine(explainer: .failure(.offline)))
        await model.run()
        #expect(model.state.translation == Sample.quick)
        #expect(model.state.failure == .offline)
    }

    @Test func aPassageOfSpacesFailsWithoutACall() async {
        let model = PanelModel(passage: "  ", engine: Sample.engine())
        await model.run()
        #expect(model.state.failure == .emptyPassage)
        #expect(model.state.translation == nil)
    }

    @Test(arguments: [GlossFailure.emptyPassage, .offline, .keyRefused, .providerFailed(status: 502), .unreadableAnswer, .translatorUnavailable, .explainerUnavailable, .localOnlyUnavailable])
    func everyFailureHasItsSentence(failure: GlossFailure) {
        #expect(failure.message.count > 10)
    }

    @Test func aProvidersErrorSaysItsStatus() {
        #expect(GlossFailure.providerFailed(status: 502).message.contains("502"))
    }
}
