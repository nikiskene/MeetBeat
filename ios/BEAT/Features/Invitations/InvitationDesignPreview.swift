#if DEBUG
import SwiftUI

/// Offline UI review fixtures. Never selected by the release build or normal app entry.
struct InvitationDesignPreview: View {
    var body: some View {
        TabView {
            NavigationStack {
                GeometryReader { canvas in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 22) {
                            MoodChip(beat: .quietTime) {}
                            InvitationBoardView(beat: .quietTime, previewInvitations: fixtures) { _ in }
                        }
                        .padding(22).frame(maxWidth: 1200).frame(maxWidth: .infinity)
                    }.environment(\.beatCanvasSize, canvas.size)
                }
                .background(BeatTheme.paper).navigationTitle("Today").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .principal) { BeatBrand() } }
            }.tabItem { Label("Today", systemImage: "sun.max") }
            Text("Invitations").tabItem { Label("Invitations", systemImage: "paperplane") }
            Text("Conversations").tabItem { Label("Conversations", systemImage: "bubble.left.and.bubble.right") }
            Text("You").tabItem { Label("You", systemImage: "person.crop.circle") }
        }
    }
    private var fixtures: [ConnectionInvitation] {
        [
            ConnectionInvitation(id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
                ownerID: UUID(), beat: .quietTime, title: "A quiet coffee. No small talk required.",
                body: "Bring your latest curiosity, or simply bring yourself. Good company doesn’t need a script.",
                comforts: ["Quiet setting", "Silence is welcome"], expiresAt: Date().addingTimeInterval(84600),
                displayName: "Alex", city: "Vienna", isMine: false),
            ConnectionInvitation(id: UUID(uuidString: "00000000-0000-0000-0000-000000000002")!,
                ownerID: UUID(), beat: .coffee, title: "Tell me about your latest obsession.",
                body: "The more specific, the better. An unhurried coffee and a conversation we didn’t plan.",
                comforts: ["Direct communication", "Time to reply"], expiresAt: Date().addingTimeInterval(43200),
                displayName: "Sam", city: "Vienna", isMine: false),
            ConnectionInvitation(id: UUID(uuidString: "00000000-0000-0000-0000-000000000003")!,
                ownerID: UUID(), beat: .outside, title: "A walk with room for silence.",
                body: "Fresh air and a little company. We can decide where the conversation goes as we go.",
                comforts: ["One-to-one", "Silence is welcome"], expiresAt: Date().addingTimeInterval(72000),
                displayName: "You", city: "Vienna", isMine: true)
        ]
    }
}
#endif
