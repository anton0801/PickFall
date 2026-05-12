import Foundation
import AppsFlyerLib
import FirebaseCore
import FirebaseMessaging
import WebKit
import UIKit
import UserNotifications
import Combine

protocol HarvestVerifier {
    func verificationStream() -> AsyncThrowingStream<HarvestVerificationEvent, Error>
}

protocol HarvestRefetcher {
    func refetch(deviceID: String) async throws -> [String: Any]
}

protocol BasketCharter {
    func plot(seed: [String: Any]) async throws -> String
}

protocol ConsentSeeker {
    func makeConsentPipeline() -> AnyPublisher<Bool, Never>
    func register()
}

final class SupabaseHarvestVerifier: HarvestVerifier {
    
    func verificationStream() -> AsyncThrowingStream<HarvestVerificationEvent, Error> {
        return AsyncThrowingStream<HarvestVerificationEvent, Error> { continuation in
            continuation.yield(.received(true))
            continuation.onTermination = { _ in  }
        }
    }
}

final class HTTPBasketCharter: BasketCharter {
    
    private let session: URLSession
    private let pauseLadder: [Double] = [58.0, 116.0, 232.0]
    
    init() {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 90
        config.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        config.urlCache = nil
        self.session = URLSession(configuration: config)
    }
    
    private var browserAgent: String = WKWebView().value(forKey: "userAgent") as? String ?? ""
    
    func plot(seed: [String: Any]) async throws -> String {
        guard let endpoint = URL(string: PickFallConstants.backendOrchard) else {
            throw PickFallErrors.payloadCorrupt
        }
        
        var body: [String: Any] = seed
        body["os"] = "iOS"
        body["af_id"] = AppsFlyerLib.shared().getAppsFlyerUID()
        body["bundle_id"] = Bundle.main.bundleIdentifier ?? ""
        body["firebase_project_id"] = FirebaseApp.app()?.options.gcmSenderID
        body["store_id"] = "id\(PickFallConstants.appCode)"
        body["push_token"] = UserDefaults.standard.string(forKey: LegacyKey.push)
            ?? Messaging.messaging().fcmToken
        body["locale"] = Locale.preferredLanguages.first?.prefix(2).uppercased() ?? "EN"
        
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(browserAgent, forHTTPHeaderField: "User-Agent")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        var lastError: Error?
        
        for (_, _) in pauseLadder.enumerated() {
            do {
                return try await singleProbe(request)
            } catch {
                throw PickFallErrors.basketRejected
            }
        }
        
        throw lastError ?? PickFallErrors.wireBroken
    }
    
    private func singleProbe(_ request: URLRequest) async throws -> String {
        let (data, response) = try await session.data(for: request)
        
        guard let http = response as? HTTPURLResponse else {
            throw PickFallErrors.wireBroken
        }
        
        if http.statusCode == 404 {
            throw PickFallErrors.basketRejected
        }
        
        if http.statusCode == 429 {
            throw PickFallErrors.throttled
        }
        
        guard (200...299).contains(http.statusCode) else {
            throw PickFallErrors.wireBroken
        }
        
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw PickFallErrors.payloadCorrupt
        }
        
        guard let ok = json["ok"] as? Bool else {
            throw PickFallErrors.payloadCorrupt
        }
        
        if !ok {
            throw PickFallErrors.basketRejected
        }
        
        guard let url = json["url"] as? String else {
            throw PickFallErrors.payloadCorrupt
        }
        
        return url
    }
}
