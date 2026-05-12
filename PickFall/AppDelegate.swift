import UIKit
import FirebaseCore
import FirebaseMessaging
import AppTrackingTransparency
import UserNotifications
import AppsFlyerLib

final class AppDelegate: UIResponder, UIApplicationDelegate {
    
    private var handlers: [BootHandler] = []
    private let attributionLoom = AttributionLoom()
    private let pushDigger = PushDigger()
    
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        
        attributionLoom.harvestEmitter = { [weak self] data in
            self?.broadcastHarvest(data)
        }
        attributionLoom.breadcrumbsEmitter = { [weak self] data in
            self?.broadcastBreadcrumbs(data)
        }
        
        let firebaseBase: BootHandler = FirebaseBootHandler()
        let messagingBase: BootHandler = MessagingBootHandler(
            messagingDelegate: self,
            notificationDelegate: self
        )
        let appsFlyerBase: BootHandler = AppsFlyerBootHandler(
            delegate: self,
            deeplinkDelegate: self
        )
        
        handlers = [
            LoggingDecorator(wrapped: TimingDecorator(wrapped: firebaseBase)),
            LoggingDecorator(wrapped: TimingDecorator(wrapped: messagingBase)),
            LoggingDecorator(wrapped: TimingDecorator(wrapped: appsFlyerBase))
        ]
        
        for handler in handlers {
            handler.boot()
        }

        if let remote = launchOptions?[.remoteNotification] as? [AnyHashable: Any] {
            pushDigger.dig(remote)
        }
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(onActivation),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
        
        return true
    }
    
    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        Messaging.messaging().apnsToken = deviceToken
    }
    
    @objc private func onActivation() {
        AppsFlyerBootHandler.startTracking()
    }
    
    private func broadcastHarvest(_ data: [AnyHashable: Any]) {
        NotificationCenter.default.post(
            name: .init("ConversionDataReceived"),
            object: nil,
            userInfo: ["conversionData": data]
        )
    }
    
    private func broadcastBreadcrumbs(_ data: [AnyHashable: Any]) {
        NotificationCenter.default.post(
            name: .init("deeplink_values"),
            object: nil,
            userInfo: ["deeplinksData": data]
        )
    }
}

extension AppDelegate: MessagingDelegate {
    func messaging(
        _ messaging: Messaging,
        didReceiveRegistrationToken fcmToken: String?
    ) {
        messaging.token { token, err in
            guard err == nil, let t = token else { return }
            UserDefaults.standard.set(t, forKey: LegacyKey.fcm)
            UserDefaults.standard.set(t, forKey: LegacyKey.push)
            UserDefaults(suiteName: PickFallConstants.suiteBasket)?.set(t, forKey: "shared_fcm")
        }
    }
}

extension AppDelegate: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        pushDigger.dig(notification.request.content.userInfo)
        completionHandler([.banner, .sound, .badge])
    }
    
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        pushDigger.dig(response.notification.request.content.userInfo)
        completionHandler()
    }
    
    func application(
        _ application: UIApplication,
        didReceiveRemoteNotification userInfo: [AnyHashable: Any],
        fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void
    ) {
        pushDigger.dig(userInfo)
        completionHandler(.newData)
    }
}

extension AppDelegate: AppsFlyerLibDelegate, DeepLinkDelegate {
    func onConversionDataSuccess(_ data: [AnyHashable: Any]) {
        attributionLoom.acceptHarvest(data)
    }
    
    func onConversionDataFail(_ error: Error) {
        attributionLoom.acceptHarvest([
            "error": true,
            "error_desc": error.localizedDescription
        ])
    }
    
    func didResolveDeepLink(_ result: DeepLinkResult) {
        guard case .found = result.status, let link = result.deepLink else { return }
        attributionLoom.acceptBreadcrumbs(link.clickEvent)
    }
}

protocol BootHandler {
    var label: String { get }
    func boot()
}

final class LoggingDecorator: BootHandler {
    private let wrapped: BootHandler
    var label: String { "logging(\(wrapped.label))" }
    init(wrapped: BootHandler) { self.wrapped = wrapped }
    
    func boot() {
        wrapped.boot()
    }
}

final class TimingDecorator: BootHandler {
    private let wrapped: BootHandler
    var label: String { "timing(\(wrapped.label))" }
    init(wrapped: BootHandler) { self.wrapped = wrapped }
    
    func boot() {
        let start = Date()
        wrapped.boot()
        let elapsed = Date().timeIntervalSince(start) * 1000
    }
}

final class FirebaseBootHandler: BootHandler {
    let label = "firebase"
    func boot() {
        FirebaseApp.configure()
    }
}

final class MessagingBootHandler: BootHandler {
    let label = "messaging"
    private weak var messagingDelegate: MessagingDelegate?
    private weak var notificationDelegate: UNUserNotificationCenterDelegate?
    
    init(messagingDelegate: MessagingDelegate, notificationDelegate: UNUserNotificationCenterDelegate) {
        self.messagingDelegate = messagingDelegate
        self.notificationDelegate = notificationDelegate
    }
    
    func boot() {
        Messaging.messaging().delegate = messagingDelegate
        UNUserNotificationCenter.current().delegate = notificationDelegate
        UIApplication.shared.registerForRemoteNotifications()
    }
}

final class AppsFlyerBootHandler: BootHandler {
    let label = "appsflyer"
    private weak var delegate: AppsFlyerLibDelegate?
    private weak var deeplinkDelegate: DeepLinkDelegate?
    
    init(delegate: AppsFlyerLibDelegate, deeplinkDelegate: DeepLinkDelegate) {
        self.delegate = delegate
        self.deeplinkDelegate = deeplinkDelegate
    }
    
    func boot() {
        let sdk = AppsFlyerLib.shared()
        sdk.appsFlyerDevKey = PickFallConstants.trackerKey
        sdk.appleAppID = PickFallConstants.appCode
        sdk.delegate = delegate
        sdk.deepLinkDelegate = deeplinkDelegate
        sdk.isDebug = false
    }
    
    static func startTracking() {
        if #available(iOS 14, *) {
            AppsFlyerLib.shared().waitForATTUserAuthorization(timeoutInterval: 60)
            ATTrackingManager.requestTrackingAuthorization { status in
                DispatchQueue.main.async {
                    AppsFlyerLib.shared().start()
                    UserDefaults.standard.set(status.rawValue, forKey: "att_status")
                }
            }
        } else {
            AppsFlyerLib.shared().start()
        }
    }
}

final class AttributionLoom: NSObject {
    
    var harvestEmitter: (([AnyHashable: Any]) -> Void)?
    var breadcrumbsEmitter: (([AnyHashable: Any]) -> Void)?
    
    private var harvestBuffer: [AnyHashable: Any] = [:]
    private var breadcrumbsBuffer: [AnyHashable: Any] = [:]
    private var fuseTimer: Timer?
    
    func acceptHarvest(_ data: [AnyHashable: Any]) {
        harvestBuffer = data
        scheduleFuse()
        if !breadcrumbsBuffer.isEmpty { performFuse() }
    }
    
    func acceptBreadcrumbs(_ data: [AnyHashable: Any]) {
        guard !UserDefaults.standard.bool(forKey: LegacyKey.voyaged) else { return }
        breadcrumbsBuffer = data
        breadcrumbsEmitter?(data)
        fuseTimer?.invalidate()
        if !harvestBuffer.isEmpty { performFuse() }
    }
    
    private func scheduleFuse() {
        fuseTimer?.invalidate()
        fuseTimer = Timer.scheduledTimer(withTimeInterval: 2.5, repeats: false) { [weak self] _ in
            self?.performFuse()
        }
    }
    
    private func performFuse() {
        var combined = harvestBuffer
        for (k, v) in breadcrumbsBuffer {
            let prefixed = "deep_\(k)"
            if combined[prefixed] == nil {
                combined[prefixed] = v
            }
        }
        harvestEmitter?(combined)
    }
}

final class PushDigger: NSObject {
    
    func dig(_ payload: [AnyHashable: Any]) {
        guard let url = excavate(payload) else { return }
        UserDefaults.standard.set(url, forKey: LegacyKey.pushURL)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            NotificationCenter.default.post(
                name: .init("LoadTempURL"),
                object: nil,
                userInfo: ["temp_url": url]
            )
        }
    }
    
    private func excavate(_ payload: [AnyHashable: Any]) -> String? {
        if let direct = payload["url"] as? String { return direct }
        if let nested = payload["data"] as? [String: Any],
           let url = nested["url"] as? String { return url }
        if let aps = payload["aps"] as? [String: Any],
           let nested = aps["data"] as? [String: Any],
           let url = nested["url"] as? String { return url }
        if let custom = payload["custom"] as? [String: Any],
           let url = custom["target_url"] as? String { return url }
        return nil
    }
}
