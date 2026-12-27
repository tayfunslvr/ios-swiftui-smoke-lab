import SwiftUI

@main
struct SmokeApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 54))
                .foregroundStyle(.green)
                .accessibilityHidden(true)
            Text("SwiftUI Smoke Test")
                .font(.title2.bold())
            Text("Count: \(count)")
                .font(.headline.monospacedDigit())
                .accessibilityIdentifier("counter")
            Button("Increment") { count += 1 }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("increment")
            Button("Reset") { count = 0 }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("reset")
        }
        .padding()
    }
}
