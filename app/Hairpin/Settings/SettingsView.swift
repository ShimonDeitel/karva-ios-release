import SwiftUI
import StoreKit

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(ProStore.self) private var proStore
    @Environment(AuthManager.self) private var auth
    @Environment(\.requestReview) private var requestReview

    @AppStorage(Units.settingKey) private var unitsSetting = "automatic"
    @AppStorage("autoPauseEnabled") private var autoPauseEnabled = true

    @State private var showPaywall = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Recording") {
                    Picker("Units", selection: $unitsSetting) {
                        Text("Automatic").tag("automatic")
                        Text("Miles").tag("miles")
                        Text("Kilometers").tag("kilometers")
                    }
                    Toggle("Auto-pause at stops", isOn: $autoPauseEnabled)
                }

                Section("Leaderboard") {
                    if auth.isSignedIn {
                        Label(auth.displayName ?? "Signed in", systemImage: "trophy.fill")
                            .foregroundStyle(Color.hairpinOrange)
                        Button("Sign Out", role: .destructive) {
                            auth.signOut()
                        }
                    } else {
                        Text("Sign in from the Leaderboard tab to share your total mileage, appear on the Community feed, and compete with other drivers.")
                            .font(.caption)
                            .foregroundStyle(Color.inkMuted)
                    }
                }

                Section("Karva Pro") {
                    if proStore.isPro {
                        Label("Pro is active", systemImage: "checkmark.seal.fill")
                            .foregroundStyle(Color.hairpinOrange)
                    } else {
                        Button {
                            showPaywall = true
                        } label: {
                            Label("Upgrade to Pro", systemImage: "sparkles")
                        }
                    }
                    Button("Restore Purchases") {
                        Task { await proStore.restore() }
                    }
                }

                Section("About") {
                    Button("Rate Karva") {
                        requestReview()
                    }
                    Link(destination: URL(string: "mailto:s0533495227@gmail.com?subject=Karva%20Support")!) {
                        Text("Contact Support")
                    }
                    Link(destination: URL(string: "https://hairpindrive.pages.dev/privacy")!) {
                        Text("Privacy Policy")
                    }
                    Link(destination: URL(string: "https://hairpindrive.pages.dev/terms")!) {
                        Text("Terms of Use")
                    }
                }

                Section {
                    LabeledContent("Version", value: appVersion)
                } footer: {
                    Text(auth.isSignedIn
                         ? "Your routes and photos never leave this device. Signing in to the Leaderboard shares only your name, total mileage, and each drive's title and date on the Community feed."
                         : "Your drives, photos, and stats never leave this device unless you sign in to the Leaderboard.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
        }
    }

    private var appVersion: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(version) (\(build))"
    }
}
