import Foundation
import Testing
@testable import Lab421Licensing

struct LocalizationTests {
    @Test func localizedResourcesProvideEveryKey() throws {
        let enBundle = try #require(PackageLocalization.resourceBundle.url(forResource: "en", withExtension: "lproj").flatMap(Bundle.init(url:)))
        let frBundle = try #require(PackageLocalization.resourceBundle.url(forResource: "fr", withExtension: "lproj").flatMap(Bundle.init(url:)))
        let esBundle = try #require(PackageLocalization.resourceBundle.url(forResource: "es", withExtension: "lproj").flatMap(Bundle.init(url:)))
        let deBundle = try #require(PackageLocalization.resourceBundle.url(forResource: "de", withExtension: "lproj").flatMap(Bundle.init(url:)))
        let itBundle = try #require(PackageLocalization.resourceBundle.url(forResource: "it", withExtension: "lproj").flatMap(Bundle.init(url:)))

        #expect(enBundle.localizedString(forKey: "license_key_required", value: nil, table: nil) == "Enter a license key.")
        #expect(frBundle.localizedString(forKey: "license_key_required", value: nil, table: nil) == "Saisissez une clé de licence.")
        #expect(esBundle.localizedString(forKey: "license_key_required", value: nil, table: nil) == "Introduce una clave de licencia.")
        #expect(deBundle.localizedString(forKey: "license_key_required", value: nil, table: nil) == "Gib einen Lizenzschlüssel ein.")
        #expect(itBundle.localizedString(forKey: "license_key_required", value: nil, table: nil) == "Inserisci una chiave di licenza.")

        #expect(enBundle.localizedString(forKey: "license_reason_license_expired", value: nil, table: nil) == "This license has expired.")
        #expect(frBundle.localizedString(forKey: "license_reason_license_expired", value: nil, table: nil) == "Cette licence a expiré.")
        #expect(esBundle.localizedString(forKey: "license_reason_license_expired", value: nil, table: nil) == "Esta licencia ha caducado.")
        #expect(deBundle.localizedString(forKey: "license_reason_license_expired", value: nil, table: nil) == "Diese Lizenz ist abgelaufen.")
        #expect(itBundle.localizedString(forKey: "license_reason_license_expired", value: nil, table: nil) == "Questa licenza è scaduta.")
    }

    @Test func licenseManagerErrorProvidesALocalizedDescriptionInEnglish() {
        withLanguageOverride("en") {
            #expect(LicenseManagerError.licenseKeyRequired.localizedDescription == "Enter a license key.")

            let storageMessage = LicenseManagerError.storage(statusCode: -25300, appName: "TestApp").localizedDescription
            #expect(storageMessage.contains("-25300"))
            // The app name appears twice in the English template ("TestApp
            // couldn't … reopen TestApp") — both interpolations must resolve.
            #expect(storageMessage.components(separatedBy: "TestApp").count - 1 == 2)

            // The server's English message is for logs; the user gets an
            // explanation of the code in their own language.
            let serverError = LicenseAPIError(code: "SEAT_LIMIT_REACHED", message: "No seats left", field: nil)
            #expect(LicenseManagerError.server(serverError).localizedDescription == serverError.localizedDescription)
            #expect(!serverError.localizedDescription.contains("No seats left"))
        }
    }

    @Test(arguments: [
        ("LICENSE_NOT_FOUND", "This license key could not be found. Check that you entered it exactly as it appears in your purchase email."),
        ("LICENSE_DISABLED", "This license has been disabled. Contact support if you think this is a mistake."),
        ("LICENSE_EXPIRED", "This license has expired."),
        ("SEAT_LIMIT_REACHED", "This license is already in use on another Mac. Deactivate it on that Mac first, or contact support if you no longer have access to it."),
        ("INVALID_TOKEN", "This license could not be verified for this app. Check that you entered the key you received for this app."),
        ("INTERNAL_ERROR", "The license server could not complete this request (INTERNAL_ERROR). Try again later, or contact support with this code."),
    ])
    func licenseAPIErrorExplainsEachServerCodeInEnglish(code: String, expected: String) {
        withLanguageOverride("en") {
            let error: any Error = LicenseAPIError(code: code, message: "server text", field: nil)
            // Through `any Error`, as apps receive it from `LicenseAPIClient`:
            // without `LocalizedError`, this read "LicenseAPIError error 1".
            #expect(error.localizedDescription == expected)
        }
    }

    @Test func licenseAPIErrorIsTranslated() {
        let error = LicenseAPIError(code: "SEAT_LIMIT_REACHED", message: "server text", field: nil)
        let expected = [
            "fr": "Cette licence est déjà utilisée sur un autre Mac. Désactivez-la d’abord sur ce Mac, ou contactez le support si vous n’y avez plus accès.",
            "de": "Diese Lizenz wird bereits auf einem anderen Mac verwendet. Deaktiviere sie zuerst auf diesem Mac oder wende dich an den Support, wenn du keinen Zugriff mehr darauf hast.",
            "es": "Esta licencia ya se está usando en otro Mac. Desactívala primero en ese Mac o contacta con soporte si ya no tienes acceso a él.",
            "it": "Questa licenza è già in uso su un altro Mac. Disattivala prima su quel Mac oppure contatta l’assistenza se non hai più accesso.",
        ]
        for (language, message) in expected {
            withLanguageOverride(language) {
                #expect(error.localizedDescription == message)
            }
        }
    }

    @Test func everyLanguageHasTheSameKeys() throws {
        func keys(_ language: String) throws -> Set<String> {
            let url = try #require(PackageLocalization.resourceBundle.url(
                forResource: "Localizable", withExtension: "strings", subdirectory: nil, localization: language
            ))
            let table = try #require(NSDictionary(contentsOf: url) as? [String: String])
            return Set(table.keys)
        }
        let english = try keys("en")
        for language in ["fr", "de", "es", "it"] {
            #expect(try keys(language) == english, "\(language) differs from en")
        }
    }

    @Test func licenseManagerErrorProvidesALocalizedDescriptionInFrench() {
        withLanguageOverride("fr") {
            #expect(LicenseManagerError.licenseKeyRequired.localizedDescription == "Saisissez une clé de licence.")

            let storageMessage = LicenseManagerError.storage(statusCode: -25300, appName: "TestApp").localizedDescription
            #expect(storageMessage.contains("-25300"))
            #expect(storageMessage.components(separatedBy: "TestApp").count - 1 == 2)
        }
    }

    @Test func licenseManagerErrorProvidesALocalizedDescriptionInSpanish() {
        withLanguageOverride("es") {
            #expect(LicenseManagerError.licenseKeyRequired.localizedDescription == "Introduce una clave de licencia.")

            let storageMessage = LicenseManagerError.storage(statusCode: -25300, appName: "TestApp").localizedDescription
            #expect(storageMessage.contains("-25300"))
            #expect(storageMessage.components(separatedBy: "TestApp").count - 1 == 2)
        }
    }

    @Test func licenseInvalidReasonProvidesALocalizedDescriptionInEnglish() {
        withLanguageOverride("en") {
            #expect(LicenseInvalidReason.deviceDeactivated.localizedDescription == "This Mac has been deactivated.")
        }
    }

    @Test func licenseInvalidReasonProvidesALocalizedDescriptionInFrench() {
        withLanguageOverride("fr") {
            #expect(LicenseInvalidReason.deviceDeactivated.localizedDescription == "Ce Mac a été désactivé.")
        }
    }

    @Test func licenseInvalidReasonProvidesALocalizedDescriptionInSpanish() {
        withLanguageOverride("es") {
            #expect(LicenseInvalidReason.deviceDeactivated.localizedDescription == "Este Mac ha sido desactivado.")
        }
    }

    @Test func licenseAccessStateProvidesALocalizedTitleAndSubtitleInEnglish() {
        withLanguageOverride("en") {
            #expect(LicenseAccessState.licensed.localizedTitle == "License active")
            #expect(
                LicenseAccessState.licensed.localizedSubtitle(appName: "TestApp", trialDaysRemaining: nil)
                    == "This Mac has an active TestApp license."
            )

            // No cached days-remaining yet (first launch, still verifying)
            // falls back to a generic message rather than a broken "nil
            // days" string.
            #expect(
                LicenseAccessState.trial.localizedSubtitle(appName: "TestApp", trialDaysRemaining: nil)
                    == "Your trial is active on this Mac."
            )
            #expect(
                LicenseAccessState.trial.localizedSubtitle(appName: "TestApp", trialDaysRemaining: 1)
                    == "1 day remaining"
            )
            #expect(
                LicenseAccessState.trial.localizedSubtitle(appName: "TestApp", trialDaysRemaining: 3)
                    == "3 days remaining"
            )

            #expect(
                LicenseAccessState.invalid(.deviceDeactivated).localizedSubtitle(appName: "TestApp", trialDaysRemaining: nil)
                    == "This Mac has been deactivated."
            )
        }
    }

    @Test func licenseAccessStateProvidesALocalizedTitleAndSubtitleInFrench() {
        withLanguageOverride("fr") {
            #expect(LicenseAccessState.licensed.localizedTitle == "Licence active")
            #expect(
                LicenseAccessState.licensed.localizedSubtitle(appName: "TestApp", trialDaysRemaining: nil)
                    == "Ce Mac possède une licence TestApp active."
            )
            #expect(
                LicenseAccessState.trial.localizedSubtitle(appName: "TestApp", trialDaysRemaining: 1)
                    == "1 jour restant"
            )
            #expect(
                LicenseAccessState.trial.localizedSubtitle(appName: "TestApp", trialDaysRemaining: 3)
                    == "3 jours restants"
            )
        }
    }

    @Test func licenseAccessStateProvidesALocalizedTitleAndSubtitleInSpanish() {
        withLanguageOverride("es") {
            #expect(LicenseAccessState.licensed.localizedTitle == "Licencia activa")
            #expect(
                LicenseAccessState.licensed.localizedSubtitle(appName: "TestApp", trialDaysRemaining: nil)
                    == "Este Mac tiene una licencia TestApp activa."
            )
            #expect(
                LicenseAccessState.trial.localizedSubtitle(appName: "TestApp", trialDaysRemaining: 1)
                    == "1 día restante"
            )
            #expect(
                LicenseAccessState.trial.localizedSubtitle(appName: "TestApp", trialDaysRemaining: 3)
                    == "3 días restantes"
            )
        }
    }

    @Test func licenseAccessStateProvidesALocalizedTitleAndSubtitleInGerman() {
        withLanguageOverride("de") {
            #expect(LicenseAccessState.licensed.localizedTitle == "Lizenz aktiv")
            #expect(
                LicenseAccessState.trial.localizedSubtitle(appName: "TestApp", trialDaysRemaining: 3)
                    == "Noch 3 Tage"
            )
        }
    }

    @Test func licenseAccessStateProvidesALocalizedTitleAndSubtitleInItalian() {
        withLanguageOverride("it") {
            #expect(LicenseAccessState.licensed.localizedTitle == "Licenza attiva")
            #expect(
                LicenseAccessState.trial.localizedSubtitle(appName: "TestApp", trialDaysRemaining: 3)
                    == "3 giorni rimanenti"
            )
        }
    }
}

/// Pins the package's resolved language for the duration of `body`. Scoped
/// via a task-local, so this can never leak into another test running
/// concurrently in a different task.
private func withLanguageOverride(_ language: String, _ body: () -> Void) {
    PackageLocalization.$languageOverrideForTesting.withValue(language, operation: body)
}
