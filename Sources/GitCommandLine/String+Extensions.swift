import Foundation

extension String {
    package func removeEmoji() -> String {
        let result = unicodeScalars.filter { scalar in
            // Always filter out variation selectors
            if scalar.value >= 0xFE00 && scalar.value <= 0xFE0F {
                return false
            }

            // Keep ASCII digits (0-9) and # even though they have isEmoji=true
            if (scalar.value >= 0x30 && scalar.value <= 0x39) || // Digits 0-9
                scalar.value == 0x23 { // Hash #
                return true
            }

            // Filter out emoji presentations and any character marked as emoji
            return !scalar.properties.isEmojiPresentation && !scalar.properties.isEmoji
        }

        return String(String.UnicodeScalarView(result))
            .trimmingCharacters(in: .whitespaces)
    }
}
