import SwiftUI
import UIKit

extension UIApplication {
    func dismissKeyboard() {
        sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

private struct DismissKeyboardOnTap: ViewModifier {
    func body(content: Content) -> some View {
        content.simultaneousGesture(
            TapGesture().onEnded { UIApplication.shared.dismissKeyboard() }
        )
    }
}

extension View {
    /// Tap anywhere outside a text field to collapse the keyboard.
    /// Applied to the root view and to every presented sheet that contains text input.
    func dismissKeyboardOnTap() -> some View { modifier(DismissKeyboardOnTap()) }
}
