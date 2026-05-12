import Foundation
import Combine

@MainActor
final class SagaOrchestrator {
    
    let state: BasketState
    
    private let outcomeSubject = PassthroughSubject<SagaOutcome, Never>()
    var outcomePublisher: AnyPublisher<SagaOutcome, Never> {
        outcomeSubject.eraseToAnyPublisher()
    }
    
    private var sequenceCompleted: Bool = false
    
    private let factories: FunctionFactories
    private let store: ChunkStore
    private let consenter: ConsentSeeker
    
    private var cancellables = Set<AnyCancellable>()
    
    private var steps: [SagaStep] = []
    
    init(factories: FunctionFactories) {
        self.factories = factories
        self.state = BasketState()
        self.store = factories.makeChunkStore()
        self.consenter = factories.makeConsenter()
        
        buildSteps()
    }
    
    private func buildSteps() {
        let onFinalize: (SagaOutcome) -> Void = { [weak self] outcome in
            self?.outcomeSubject.send(outcome)
        }
        
        steps = [
            PushURLSagaStep(state: state, store: store, onFinalize: onFinalize),
            VerificationSagaStep(state: state, verifier: factories.makeVerifier()),
            OrganicSagaStep(state: state, store: store, refetcher: factories.makeRefetcher()),
            BasketDiscoverySagaStep(
                state: state,
                store: store,
                charter: factories.makeCharter(),
                onFinalize: onFinalize
            )
        ]
    }
    
    func warmUp() {
        let bundle = store.loadBundle()
        state.hydrate(from: bundle)
    }
    
    func ingestHarvest(_ raw: [String: Any]) {
        let mapped = raw.mapValues { "\($0)" }
        state.updateHarvest(mapped)
        store.saveHarvest(mapped)
    }
    
    func ingestBreadcrumbs(_ raw: [String: Any]) {
        let mapped = raw.mapValues { "\($0)" }
        state.updateBreadcrumbs(mapped)
        store.saveBreadcrumbs(mapped)
    }
    
    func runSaga() async {
        guard !sequenceCompleted else { return }
        
        var executedSteps: [SagaStep] = []
        
        for step in steps {
            do {
                let finalized = try await step.forward()
                executedSteps.append(step)
                
                if finalized {
                    sequenceCompleted = true
                    return
                }
            } catch {
                let errors = (error as? PickFallErrors) ?? PickFallErrors.wireBroken
                
                await compensateAll(executedSteps)
                
                sequenceCompleted = true
                outcomeSubject.send(.driftToMain)
                return
            }
        }
    }
    
    func acceptConsent() async {
        let priorBlessed = state.consentBlessed
        let priorDeclined = state.consentDeclined
        
        let granted: Bool = await withCheckedContinuation { continuation in
            consenter.makeConsentPipeline()
                .sink { granted in
                    continuation.resume(returning: granted)
                }
                .store(in: &cancellables)
        }
        
        let now = Date()
        
        if granted {
            state.recordConsent(blessed: true, declined: false, touched: now)
            consenter.register()
        } else {
            state.recordConsent(blessed: false, declined: true, touched: now)
        }
        
        _ = priorBlessed
        _ = priorDeclined
        
        store.saveConsent(blessed: state.consentBlessed, declined: state.consentDeclined, touched: now)
        
        outcomeSubject.send(.driftToWeb)
    }
    
    func deferConsent() {
        let now = Date()
        state.recordConsent(blessed: state.consentBlessed, declined: state.consentDeclined, touched: now)
        store.saveConsent(blessed: state.consentBlessed, declined: state.consentDeclined, touched: now)
        outcomeSubject.send(.driftToWeb)
    }
    
    func reportDeadlineHit() -> Bool {
        guard !sequenceCompleted else {
            return false
        }
        sequenceCompleted = true
        return true
    }
    
    private func compensateAll(_ executed: [SagaStep]) async {
        for step in executed.reversed() {
            await step.compensate()
        }
    }
}
