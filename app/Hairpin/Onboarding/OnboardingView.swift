import SwiftUI

struct OnboardingView: View {
    @AppStorage("hasOnboarded") private var hasOnboarded = false
    @Environment(DriveRecorder.self) private var recorder
    @State private var page = 0
    @State private var drawn = false

    var body: some View {
        ZStack {
            Color(red: 0.075, green: 0.078, blue: 0.094)
                .ignoresSafeArea()

            TabView(selection: $page) {
                welcome.tag(0)
                explainer.tag(1)
                permission.tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))
        }
    }

    private var welcome: some View {
        VStack(spacing: 24) {
            Spacer()
            KarvaGlyph()
                .trim(from: 0, to: drawn ? 1 : 0)
                .stroke(
                    LinearGradient.blaze,
                    style: StrokeStyle(lineWidth: 20, lineCap: .round, lineJoin: .round))
                .frame(width: 120, height: 120)
                .shadow(color: Color.hairpinOrange.opacity(0.5), radius: 20)
                .onAppear {
                    withAnimation(.easeInOut(duration: 1.2).delay(0.2)) { drawn = true }
                }
            Text("KARVA")
                .font(.system(size: 40, weight: .heavy))
                .kerning(6)
                .foregroundStyle(.white)
            Text("Every drive tells a story.")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white.opacity(0.65))
            Spacer()
            nextButton("Get Started") { withAnimation { page = 1 } }
        }
        .padding(24)
    }

    private var explainer: some View {
        VStack(alignment: .leading, spacing: 26) {
            Spacer()
            step("record.circle.fill", "Record any drive",
                 "Road trips, canyon runs, grocery missions. Route, distance, and speed, all captured.")
            step("photo.on.rectangle.angled.fill", "Add photos, build albums",
                 "Attach shots from the road and organize whole trips into albums.")
            step("square.and.arrow.up.fill", "Share beautiful cards",
                 "Turn every drive into a poster-quality stat card in five themes.")
            Spacer()
            nextButton("Next") { withAnimation { page = 2 } }
        }
        .padding(28)
    }

    private var permission: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "location.circle.fill")
                .font(.system(size: 70))
                .foregroundStyle(Color.hairpinOrange)
            Text("One thing first")
                .font(.title.weight(.heavy))
                .foregroundStyle(.white)
            Text("Karva needs location access while you record. Recording only runs when you press GO, and your routes never leave your iPhone.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.65))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 26)
            Spacer()
            nextButton("Enable Location") {
                recorder.requestPermission()
                hasOnboarded = true
            }
            Button("Maybe Later") {
                hasOnboarded = true
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white.opacity(0.5))
            .padding(.bottom, 8)
        }
        .padding(24)
    }

    private func step(_ icon: String, _ title: String, _ subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(Color.hairpinOrange)
                .frame(width: 34)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
    }

    private func nextButton(_ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(LinearGradient.blaze, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .padding(.bottom, 34)
    }
}
