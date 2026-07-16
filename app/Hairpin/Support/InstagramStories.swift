import UIKit

/// Direct "Share to Instagram Stories" for share-card images, via Meta's
/// pasteboard handoff (instagram-stories://share).
///
/// Requires a Facebook App ID (free, from developers.facebook.com/apps) —
/// Instagram's pasteboard API rejects the share without one, showing
/// "The app you shared from doesn't currently support sharing to Stories."
/// Fill in `facebookAppID` once you have one; until then `isAvailable` stays
/// false and the button that would call this stays hidden, so nothing breaks —
/// the existing ShareLink share sheet already offers Instagram as a destination.
///
/// Video backgrounds are NOT reliably supported via this path on iOS (Meta's
/// docs only show iOS code samples for image backgrounds, not video), so
/// Drive/Album Reels keep using the standard ShareLink instead of this helper.
enum InstagramStories {
    static let facebookAppID = ""

    static var isAvailable: Bool {
        guard !facebookAppID.isEmpty, let url = URL(string: "instagram-stories://share") else { return false }
        return UIApplication.shared.canOpenURL(url)
    }

    /// Shares a rendered image as the background of a new Instagram Story.
    static func shareImage(_ image: UIImage) {
        guard isAvailable,
              let data = image.pngData(),
              let url = URL(string: "instagram-stories://share?source_application=\(facebookAppID)")
        else { return }
        let pasteboardItems: [String: Any] = [
            "com.instagram.sharedSticker.backgroundImage": data,
        ]
        let expiration = Date().addingTimeInterval(60 * 5)
        UIPasteboard.general.setItems([pasteboardItems], options: [.expirationDate: expiration])
        UIApplication.shared.open(url)
    }
}
