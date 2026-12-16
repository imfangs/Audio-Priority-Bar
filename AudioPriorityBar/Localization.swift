import AudioPriorityCore
import Foundation

/// Runtime localization lookup backed by the compiled String Catalog
/// (`Localizable.xcstrings`), respecting the in-app `AppLanguage` override
/// without requiring an app restart.
@MainActor
enum L10n {
    static var language: AppLanguage = .system

    static func bundle(for language: AppLanguage = L10n.language, in root: Bundle = .main) -> Bundle {
        let code: String? = switch language {
        case .system:
            root.preferredLocalizations.first
        case .zhHans:
            "zh-Hans"
        case .en:
            "en"
        }
        if let code,
           let path = root.path(forResource: code, ofType: "lproj"),
           let localized = Bundle(path: path) {
            return localized
        }
        return root
    }

    static func tr(_ key: String, language: AppLanguage = L10n.language) -> String {
        bundle(for: language).localizedString(forKey: key, value: key, table: nil)
    }

    static func format(_ key: String, _ args: CVarArg..., language: AppLanguage = L10n.language) -> String {
        let template = tr(key, language: language)
        return String(format: template, locale: language.locale, arguments: args)
    }
}
