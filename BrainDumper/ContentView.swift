import SwiftUI

struct ContentView: View {
    @State private var selectedTab: Int = 1

    var body: some View {
        TabView(selection: $selectedTab) {
            TodayView()
                .tabItem { Label("Today", systemImage: "sun.max.fill") }
                .tag(0)

            CaptureView(onCaptured: { selectedTab = 0 })
                .tabItem { Label("Capture", systemImage: "mic.circle.fill") }
                .tag(1)

            TasksView()
                .tabItem { Label("All", systemImage: "list.bullet") }
                .tag(2)
        }
    }
}

#Preview {
    ContentView()
}
