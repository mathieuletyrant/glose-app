/// What the panel shows for a passage, step after step.
public struct PanelState: Equatable, Sendable {
    public private(set) var quickTranslation: String?
    public private(set) var gloss: Gloss?
    public private(set) var failure: GlossFailure?
    /// Why Apple gave no quick translation.
    public private(set) var quickFailure: GlossFailure?
    public private(set) var isFinished = false

    public init() {}

    /// The translation to show: the gloss's once it is there, Apple's until then.
    public var translation: String? { gloss?.translation ?? quickTranslation }

    /// Apple's translation is on screen and the gloss is still expected.
    public var isRefining: Bool { quickTranslation != nil && isWaiting }

    /// Nothing is settled yet: the gloss may still come.
    public var isWaiting: Bool { gloss == nil && failure == nil && !isFinished }

    /// What to say went wrong: nothing while the gloss may still come, nor once it is there. When neither Apple nor
    /// an explainer answered, both reasons, Apple's first.
    public var failures: [GlossFailure] {
        guard gloss == nil, let failure else { return [] }
        guard let quickFailure, quickFailure != failure else { return [failure] }
        return [quickFailure, failure]
    }

    public mutating func apply(_ step: GlossStep) {
        switch step {
        case let .quickTranslation(translation): quickTranslation = translation
        case let .gloss(gloss): self.gloss = gloss
        case let .noQuickTranslation(failure): quickFailure = failure
        case let .failed(failure): self.failure = failure
        }
    }

    /// The engine's stream ended.
    public mutating func finish() {
        isFinished = true
    }
}
