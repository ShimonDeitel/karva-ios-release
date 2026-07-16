import SwiftUI
import SwiftData

@main
struct KarvaApp: App {
    @State private var recorder = DriveRecorder()
    @State private var proStore = ProStore()
    @State private var auth = AuthManager()

    private let container: ModelContainer

    init() {
        if CommandLine.arguments.contains("-uitest") || CommandLine.arguments.contains("-skipOnboarding") {
            UserDefaults.standard.set(true, forKey: "hasOnboarded")
        }
        if CommandLine.arguments.contains("-resetOnboarding") {
            UserDefaults.standard.set(false, forKey: "hasOnboarded")
        }
        // -uitest already resets SwiftData to a fresh in-memory store per launch;
        // do the same for this persisted flag so every automated test run starts
        // from a deterministic "free Reel available" state, independent of how
        // many Reels earlier test runs on this simulator have created.
        if CommandLine.arguments.contains("-uitest") {
            UserDefaults.standard.set(false, forKey: "hasUsedFreeReel")
        }
        let schema = Schema([Drive.self, DrivePhoto.self, Album.self])
        let inMemory = CommandLine.arguments.contains("-uitest")
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        do {
            container = try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Could not create model container: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(recorder)
                .environment(proStore)
                .environment(auth)
                .tint(.hairpinOrange)
                .task {
                    proStore.startListening()
                    await proStore.load()
                }
        }
        .modelContainer(container)
    }
}

struct ContentView: View {
    @AppStorage("hasOnboarded") private var hasOnboarded = false
    @Environment(\.modelContext) private var context

    var body: some View {
        Group {
            if hasOnboarded {
                TabView {
                    FeedView()
                        .tabItem { Label("Feed", systemImage: "rectangle.grid.1x2.fill") }
                    RecordView()
                        .tabItem { Label("Record", systemImage: "record.circle") }
                    AlbumsView()
                        .tabItem { Label("Albums", systemImage: "square.stack.fill") }
                    LeaderboardView()
                        .tabItem { Label("Leaderboard", systemImage: "trophy.fill") }
                    YouView()
                        .tabItem { Label("You", systemImage: "person.crop.circle.fill") }
                }
                .dismissKeyboardOnTap()
            } else {
                OnboardingView()
            }
        }
        .task {
            if CommandLine.arguments.contains("-demoData") {
                DemoData.seedIfNeeded(context)
            }
        }
    }
}
