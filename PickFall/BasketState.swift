import Foundation
import Combine

final class BasketState: ObservableObject {
    
    @Published private(set) var harvest: [String: String] = [:]
    @Published private(set) var breadcrumbs: [String: String] = [:]
    @Published private(set) var ripeURL: String?
    @Published private(set) var ripeMode: String?
    @Published private(set) var pristine: Bool = true
    @Published private(set) var fixed: Bool = false
    @Published private(set) var consentBlessed: Bool = false
    @Published private(set) var consentDeclined: Bool = false
    @Published private(set) var consentTouched: Date?
    @Published private(set) var organicHandled: Bool = false
    
    var harvestReady: Bool { !harvest.isEmpty }
    var organicSource: Bool { harvest["af_status"] == "Organic" }
    
    var consentReady: Bool {
        guard !consentBlessed && !consentDeclined else { return false }
        if let date = consentTouched {
            let elapsed = Date().timeIntervalSince(date) / 86400
            return elapsed >= 3
        }
        return true
    }
    
    func updateHarvest(_ data: [String: String]) { harvest = data }
    func updateBreadcrumbs(_ data: [String: String]) { breadcrumbs = data }
    
    func placeRipe(url: String, mode: String) {
        ripeURL = url
        ripeMode = mode
    }
    
    func sealPristine() {
        pristine = false
        fixed = true
    }
    
    func unsealForRollback() { fixed = false }
    
    func recordConsent(blessed: Bool, declined: Bool, touched: Date?) {
        consentBlessed = blessed
        consentDeclined = declined
        consentTouched = touched
    }
    
    func markOrganicHandled() { organicHandled = true }
    func unmarkOrganicHandled() { organicHandled = false }
    
    func hydrate(from bundle: BasketBundle) {
        harvest = bundle.harvest
        breadcrumbs = bundle.breadcrumbs
        ripeURL = bundle.ripeURL
        ripeMode = bundle.ripeMode
        pristine = bundle.pristine
        consentBlessed = bundle.consentBlessed
        consentDeclined = bundle.consentDeclined
        consentTouched = bundle.consentTouched
    }
}
