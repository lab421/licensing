import Foundation

/// Looks up this package's own bundled strings (`Resources/*.lproj`).
///
/// Goes through a specific `.lproj` sub-bundle rather than calling
/// `Bundle.module.localizedString` directly: `Bundle.module` doesn't reliably
/// pick the right language for a bare SPM resource bundle (e.g. under
/// `swift run`), so the preferred language is resolved by hand.
enum PackageLocalization {
    /// Test-only override of the resolved language, bypassing the system's
    /// preferred-language resolution below. Not part of the public API —
    /// production code always follows system locale; only visible to tests
    /// via `@testable import`, so they can pin a language and stop depending
    /// on the machine's own locale to know what "the English string"
    /// resolves to. A task-local rather than a plain global: scoped to
    /// whichever task binds it via `withValue`, so parallel tests can't leak
    /// their override into one another.
    @TaskLocal
    static var languageOverrideForTesting: String?

    /// This package's resource bundle. SwiftPM's generated `Bundle.module`
    /// only looks at the app's root folder and the build folder, and stops
    /// the app with `fatalError` when neither has it. An app bundle keeps
    /// resources in `Contents/Resources` (where Xcode puts them, and where an
    /// app assembled by a script should copy this bundle), so look there,
    /// next to the code, and next to the executable first.
    static let resourceBundle: Bundle = {
        let name = "Lab421Licensing_Lab421Licensing.bundle"
        let code = Bundle(for: BundleMarker.self)
        let folders = [
            Bundle.main.resourceURL,
            Bundle.main.bundleURL,
            code.resourceURL,
            code.bundleURL.deletingLastPathComponent(),
            Bundle.main.executableURL?.deletingLastPathComponent(),
        ]
        for case let folder? in folders {
            let url = folder.appendingPathComponent(name)
            if FileManager.default.fileExists(atPath: url.path), let bundle = Bundle(url: url) {
                return bundle
            }
        }
        return Bundle.module
    }()

    private final class BundleMarker {}

    private static var bundle: Bundle {
        let languageCode: String
        if let languageOverrideForTesting {
            languageCode = languageOverrideForTesting
        } else {
            let preferred = Bundle.preferredLocalizations(
                from: resourceBundle.localizations,
                forPreferences: Locale.preferredLanguages
            )
            languageCode = preferred.first ?? "en"
        }
        // Asked of the bundle rather than built from its path: depending on
        // the build system, the `.lproj` folders sit at the bundle's root or
        // in `Contents/Resources`.
        if let lprojURL = resourceBundle.url(forResource: languageCode, withExtension: "lproj"),
           let localized = Bundle(url: lprojURL) {
            return localized
        }
        return resourceBundle
    }

    static func string(_ key: String) -> String {
        bundle.localizedString(forKey: key, value: key, table: nil)
    }

    static func format(_ key: String, _ arguments: CVarArg...) -> String {
        String(format: bundle.localizedString(forKey: key, value: key, table: nil), arguments: arguments)
    }

    static func trialRemainingText(days: Int) -> String {
        days == 1 ? format("trial_day_remaining", days) : format("trial_days_remaining", days)
    }
}

extension LicenseManagerError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .licenseKeyRequired:
            PackageLocalization.string("license_key_required")
        case .storage(let statusCode, let appName):
            PackageLocalization.format("license_storage_error", appName, statusCode)
        case .server(let apiError):
            apiError.localizedDescription
        case .serverUnavailable:
            PackageLocalization.string("license_server_unavailable")
        case .validationUnavailable:
            PackageLocalization.string("license_validation_unavailable")
        case .importDeviceMismatch:
            PackageLocalization.string("license_import_device_mismatch")
        case .importExpired:
            PackageLocalization.string("license_import_expired")
        case .importInvalid:
            PackageLocalization.string("license_import_invalid")
        }
    }
}

/// Explains a refused license request in the user's language. The server's
/// own `message` is English and meant for logs, so only the `code` is used;
/// an unknown code is shown so support can tell what happened.
extension LicenseAPIError: LocalizedError {
    public var errorDescription: String? {
        switch code {
        case "LICENSE_NOT_FOUND":
            PackageLocalization.string("license_error_license_not_found")
        case "LICENSE_DISABLED":
            PackageLocalization.string("license_error_license_disabled")
        case "LICENSE_EXPIRED":
            PackageLocalization.string("license_reason_license_expired")
        case "SEAT_LIMIT_REACHED":
            PackageLocalization.string("license_error_seat_limit_reached")
        case "INVALID_TOKEN":
            // Raised by `LicenseManager`, not the server: the server accepted
            // the key but its signed proof isn't for this app or this Mac,
            // typically a key bought for another app.
            PackageLocalization.string("license_error_invalid_token")
        default:
            PackageLocalization.format("license_error_server_rejected", code)
        }
    }
}

extension LicenseInvalidReason: LocalizedError {
    public var errorDescription: String? {
        PackageLocalization.string("license_reason_\(rawValue)")
    }
}

public extension LicenseAccessState {
    /// Localized status headline for this access state. Carries no icon or
    /// color choice — that's a presentation decision the host app makes.
    var localizedTitle: String {
        switch self {
        case .licensed:
            PackageLocalization.string("license_active")
        case .trial, .trialGracePeriod:
            PackageLocalization.string("trial_mode")
        case .trialUnverified, .trialGracePeriodExpired:
            PackageLocalization.string("trial_unverified")
        case .trialExpired:
            PackageLocalization.string("trial_expired")
        case .invalid:
            PackageLocalization.string("license_invalid")
        case .bypassed:
            PackageLocalization.string("license_not_required")
        }
    }

    /// Localized status detail text.
    /// - Parameters:
    ///   - appName: Interpolated into subtitles that name the app.
    ///   - trialDaysRemaining: Used only for `.trial`, to show a countdown
    ///     once known (`LicenseManager.trialDaysRemaining` is `nil` until the
    ///     first successful server check); falls back to a generic message
    ///     until then.
    func localizedSubtitle(appName: String, trialDaysRemaining: Int?) -> String {
        switch self {
        case .licensed:
            PackageLocalization.format("license_active_subtitle", appName)
        case .trial:
            trialDaysRemaining.map(PackageLocalization.trialRemainingText)
                ?? PackageLocalization.string("trial_active_subtitle")
        case .trialGracePeriod(let deadline):
            PackageLocalization.format("trial_grace_period_subtitle", appName, Self.hoursRemaining(until: deadline))
        case .trialUnverified, .trialGracePeriodExpired:
            PackageLocalization.format("trial_unverified_subtitle", appName)
        case .trialExpired:
            PackageLocalization.string("trial_expired_subtitle")
        case .invalid(let reason):
            reason.localizedDescription
        case .bypassed:
            PackageLocalization.string("license_not_required")
        }
    }

    private static func hoursRemaining(until deadline: Date) -> Int {
        max(1, Int(deadline.timeIntervalSinceNow / 3600))
    }
}
