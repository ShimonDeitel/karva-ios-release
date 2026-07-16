import SwiftUI

struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(ProStore.self) private var proStore
    @State private var drawn = false

    var body: some View {
        ZStack {
            Color(red: 0.075, green: 0.078, blue: 0.094)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white.opacity(0.6))
                            .padding(10)
                            .background(.white.opacity(0.08), in: Circle())
                    }
                    .accessibilityIdentifier("closePaywallButton")
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)

                Spacer()

                KarvaGlyph()
                    .trim(from: 0, to: drawn ? 1 : 0)
                    .stroke(
                        LinearGradient.blaze,
                        style: StrokeStyle(lineWidth: 16, lineCap: .round, lineJoin: .round))
                    .frame(width: 96, height: 96)
                    .shadow(color: Color.hairpinOrange.opacity(0.5), radius: 18)
                    .animation(.easeInOut(duration: 1.1), value: drawn)

                Text("Karva Pro")
                    .font(.system(size: 32, weight: .heavy))
                    .foregroundStyle(.white)
                    .padding(.top, 22)

                Text("Drive it. Frame it. Keep it.")
                    .font(.headline)
                    .foregroundStyle(.white.opacity(0.65))
                    .padding(.top, 4)

                VStack(alignment: .leading, spacing: 16) {
                    feature("sparkles.tv.fill", "Unlimited Reels",
                            "Turn any drive, or a whole album, into a shareable video. Your first one's free.")
                    feature("paintpalette.fill", "All five card themes",
                            "Asphalt, Map, and Photo backgrounds for every drive.")
                    feature("square.stack.fill", "Unlimited albums",
                            "Organize every road trip, car, and season.")
                    feature("arrow.down.doc.fill", "GPX export",
                            "Take your routes anywhere as standard GPX files.")
                }
                .padding(.horizontal, 34)
                .padding(.top, 30)

                Spacer()

                VStack(spacing: 12) {
                    Button {
                        Task {
                            if await proStore.purchase() {
                                Haptics.success()
                                dismiss()
                            }
                        }
                    } label: {
                        Group {
                            if proStore.purchaseInFlight {
                                ProgressView().tint(.white)
                            } else if let product = proStore.product {
                                Text("Subscribe for \(product.displayPrice)/month")
                            } else {
                                Text("Subscribe")
                            }
                        }
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(LinearGradient.blaze, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .disabled(proStore.product == nil || proStore.purchaseInFlight)
                    .accessibilityIdentifier("subscribeButton")

                    Button("Restore Purchases") {
                        Task {
                            await proStore.restore()
                            if proStore.isPro { dismiss() }
                        }
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.6))

                    Text("Auto-renews monthly until canceled in Settings. Cancel anytime.")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.4))
                        .multilineTextAlignment(.center)

                    HStack(spacing: 16) {
                        Link("Privacy Policy", destination: URL(string: "https://hairpindrive.pages.dev/privacy")!)
                        Link("Terms of Use", destination: URL(string: "https://hairpindrive.pages.dev/terms")!)
                    }
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.4))
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 20)
            }
        }
        .onAppear { drawn = true }
    }

    private func feature(_ icon: String, _ title: String, _ subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(Color.hairpinOrange)
                .frame(width: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.55))
            }
        }
    }
}
