import Foundation

protocol ChunkStore {
    func saveHarvest(_ data: [String: String])
    func saveBreadcrumbs(_ data: [String: String])
    func saveRipe(url: String, mode: String)
    func saveConsent(blessed: Bool, declined: Bool, touched: Date?)
    func markVoyaged()
    func loadBundle() -> BasketBundle
    func eraseRipe()
}

final class FileChunkStore: ChunkStore {
    
    private let fm = FileManager.default
    private let baseDir: URL
    private let suiteStore: UserDefaults
    private let homeStore: UserDefaults
    
    init() {
        let documents = fm.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.baseDir = documents.appendingPathComponent("PickFallBasket", isDirectory: true)
        
        if !fm.fileExists(atPath: baseDir.path) {
            try? fm.createDirectory(at: baseDir, withIntermediateDirectories: true)
        }
        
        self.suiteStore = UserDefaults(suiteName: PickFallConstants.suiteBasket)!
        self.homeStore = UserDefaults.standard
    }
    
    func saveHarvest(_ data: [String: String]) {
        guard let encoded = encode(data) else { return }
        writeFile(name: ChunkFile.harvest, contents: encoded)
    }
    
    func saveBreadcrumbs(_ data: [String: String]) {
        guard let encoded = encode(data) else { return }
        let masked = mask(encoded)
        writeFile(name: ChunkFile.breadcrumbs, contents: masked)
    }
    
    func saveRipe(url: String, mode: String) {
        writeFile(name: ChunkFile.ripeURL, contents: url)
        writeFile(name: ChunkFile.ripeMode, contents: mode)
        suiteStore.set(url, forKey: LegacyKey.standaloneURL)
        homeStore.set(url, forKey: LegacyKey.standaloneURL)
    }
    
    func saveConsent(blessed: Bool, declined: Bool, touched: Date?) {
        if blessed { touch(name: ChunkFile.consentBlessed) }
        else { removeFile(name: ChunkFile.consentBlessed) }
        
        if declined { touch(name: ChunkFile.consentDeclined) }
        else { removeFile(name: ChunkFile.consentDeclined) }
        
        if let touched = touched {
            let ms = String(touched.timeIntervalSince1970 * 1000)
            writeFile(name: ChunkFile.consentTouched, contents: ms)
        }
    }
    
    func markVoyaged() {
        touch(name: ChunkFile.pristine)
        homeStore.set(true, forKey: LegacyKey.voyaged)
        suiteStore.set(true, forKey: LegacyKey.voyaged)
    }
    
    func eraseRipe() {
        removeFile(name: ChunkFile.ripeURL)
        removeFile(name: ChunkFile.ripeMode)
        suiteStore.removeObject(forKey: LegacyKey.standaloneURL)
        homeStore.removeObject(forKey: LegacyKey.standaloneURL)
    }
    
    func loadBundle() -> BasketBundle {
        let harvestRaw = readFile(name: ChunkFile.harvest) ?? ""
        let harvest = decode(harvestRaw) ?? [:]
        
        let breadcrumbsMasked = readFile(name: ChunkFile.breadcrumbs) ?? ""
        let breadcrumbsRaw = unmask(breadcrumbsMasked) ?? ""
        let breadcrumbs = decode(breadcrumbsRaw) ?? [:]
        
        let ripeURL = readFile(name: ChunkFile.ripeURL)
        let ripeMode = readFile(name: ChunkFile.ripeMode)
        
        let voyaged = fm.fileExists(atPath: pathFor(name: ChunkFile.pristine).path)
        
        let blessed = fm.fileExists(atPath: pathFor(name: ChunkFile.consentBlessed).path)
        let declined = fm.fileExists(atPath: pathFor(name: ChunkFile.consentDeclined).path)
        
        let touchedRaw = readFile(name: ChunkFile.consentTouched) ?? ""
        let touched: Date? = {
            guard let ms = Double(touchedRaw), ms > 0 else { return nil }
            return Date(timeIntervalSince1970: ms / 1000)
        }()
        
        return BasketBundle(
            harvest: harvest,
            breadcrumbs: breadcrumbs,
            ripeURL: ripeURL,
            ripeMode: ripeMode,
            pristine: !voyaged,
            consentBlessed: blessed,
            consentDeclined: declined,
            consentTouched: touched
        )
    }
    
    private func pathFor(name: String) -> URL {
        baseDir.appendingPathComponent(name)
    }
    
    private func writeFile(name: String, contents: String) {
        let url = pathFor(name: name)
        try? contents.write(to: url, atomically: true, encoding: .utf8)
    }
    
    private func readFile(name: String) -> String? {
        let url = pathFor(name: name)
        return try? String(contentsOf: url, encoding: .utf8)
    }
    
    private func touch(name: String) {
        let url = pathFor(name: name)
        if !fm.fileExists(atPath: url.path) {
            fm.createFile(atPath: url.path, contents: nil)
        }
    }
    
    private func removeFile(name: String) {
        let url = pathFor(name: name)
        try? fm.removeItem(at: url)
    }
    
    private func encode(_ dict: [String: String]) -> String? {
        let any = dict.mapValues { $0 as Any }
        guard let data = try? JSONSerialization.data(withJSONObject: any),
              let text = String(data: data, encoding: .utf8) else {
            return nil
        }
        return text
    }
    
    private func decode(_ text: String) -> [String: String]? {
        guard let data = text.data(using: .utf8),
              let any = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        return any.mapValues { "\($0)" }
    }
    
    private func mask(_ input: String) -> String {
        let b64 = Data(input.utf8).base64EncodedString()
        return b64
            .replacingOccurrences(of: "=", with: "{")
            .replacingOccurrences(of: "+", with: "}")
    }
    
    private func unmask(_ input: String) -> String? {
        let b64 = input
            .replacingOccurrences(of: "{", with: "=")
            .replacingOccurrences(of: "}", with: "+")
        guard let data = Data(base64Encoded: b64),
              let text = String(data: data, encoding: .utf8) else {
            return nil
        }
        return text
    }
}
