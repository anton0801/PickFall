import Foundation
import AppsFlyerLib

protocol SagaStep: AnyObject {
    var name: String { get }
    func forward() async throws -> Bool
    func compensate() async
}

final class PushURLSagaStep: SagaStep {
    let name = "push-url"
    
    private let state: BasketState
    private let store: ChunkStore
    private let onFinalize: (SagaOutcome) -> Void
    
    init(state: BasketState, store: ChunkStore, onFinalize: @escaping (SagaOutcome) -> Void) {
        self.state = state
        self.store = store
        self.onFinalize = onFinalize
    }
    
    func forward() async throws -> Bool {
        guard let tempURL = UserDefaults.standard.string(forKey: LegacyKey.pushURL),
              !tempURL.isEmpty else {
            return false
        }
        
        let needsConsent = state.consentReady
        
        await MainActor.run {
            state.placeRipe(url: tempURL, mode: "Active")
            state.sealPristine()
        }
        store.saveRipe(url: tempURL, mode: "Active")
        store.markVoyaged()
        
        UserDefaults.standard.removeObject(forKey: LegacyKey.pushURL)
        
        let outcome: SagaOutcome = needsConsent ? .askConsent : .driftToWeb
        await MainActor.run { onFinalize(outcome) }
        return true
    }
    
    func compensate() async {
        await MainActor.run { state.unsealForRollback() }
        store.eraseRipe()
    }
}

final class VerificationSagaStep: SagaStep {
    let name = "verification"
    
    private let state: BasketState
    private let verifier: HarvestVerifier
    
    init(state: BasketState, verifier: HarvestVerifier) {
        self.state = state
        self.verifier = verifier
    }
    
    func forward() async throws -> Bool {
        guard state.harvestReady else {
            return true
        }
        
        let stream = verifier.verificationStream()
        
        do {
            for try await event in stream {
                switch event {
                case .starting:
                    continue
                case .received(let success):
                    if success {
                        return false
                    } else {
                        throw PickFallErrors.verificationFell
                    }
                case .errored(let errors):
                    throw errors
                }
            }
        } catch {
            if let pfError = error as? PickFallErrors {
                throw pfError
            }
            throw PickFallErrors.verificationFell
        }
        
        throw PickFallErrors.verificationFell
    }
    
    func compensate() async {
    }
}

final class OrganicSagaStep: SagaStep {
    let name = "organic"
    
    private let state: BasketState
    private let store: ChunkStore
    private let refetcher: HarvestRefetcher
    
    init(state: BasketState, store: ChunkStore, refetcher: HarvestRefetcher) {
        self.state = state
        self.store = store
        self.refetcher = refetcher
    }
    
    func forward() async throws -> Bool {
        guard state.organicSource && state.pristine && !state.organicHandled else {
            return false
        }
        
        await MainActor.run { state.markOrganicHandled() }
        
        try? await Task.sleep(nanoseconds: 5_000_000_000)
        
        let deviceID = AppsFlyerLib.shared().getAppsFlyerUID()
        
        do {
            var fetched = try await refetcher.refetch(deviceID: deviceID)
            
            for (k, v) in state.breadcrumbs {
                if fetched[k] == nil {
                    fetched[k] = v
                }
            }
            
            let mapped = fetched.mapValues { "\($0)" }
            await MainActor.run { state.updateHarvest(mapped) }
            store.saveHarvest(mapped)
        } catch {
        }
        
        return false
    }
    
    func compensate() async {
        await MainActor.run { state.unmarkOrganicHandled() }
    }
}

final class BasketDiscoverySagaStep: SagaStep {
    let name = "basket-discovery"
    
    private let state: BasketState
    private let store: ChunkStore
    private let charter: BasketCharter
    private let onFinalize: (SagaOutcome) -> Void
    
    init(
        state: BasketState,
        store: ChunkStore,
        charter: BasketCharter,
        onFinalize: @escaping (SagaOutcome) -> Void
    ) {
        self.state = state
        self.store = store
        self.charter = charter
        self.onFinalize = onFinalize
    }
    
    func forward() async throws -> Bool {
        guard state.harvestReady else {
            return true
        }
        
        let seed = state.harvest.mapValues { $0 as Any }
        
        let url = try await charter.plot(seed: seed)
        
        let needsConsent = state.consentReady
        
        await MainActor.run {
            state.placeRipe(url: url, mode: "Active")
            state.sealPristine()
        }
        store.saveRipe(url: url, mode: "Active")
        store.markVoyaged()
        
        UserDefaults.standard.removeObject(forKey: LegacyKey.pushURL)
        
        let outcome: SagaOutcome = needsConsent ? .askConsent : .driftToWeb
        await MainActor.run { onFinalize(outcome) }
        return true
    }
    
    func compensate() async {
        await MainActor.run { state.unsealForRollback() }
        store.eraseRipe()
    }
}
