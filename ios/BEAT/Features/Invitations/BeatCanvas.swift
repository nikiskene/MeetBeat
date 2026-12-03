import SwiftUI

enum BeatCanvasMode: Equatable {
    case compact, spacious, split
    static func resolve(_ size: CGSize, accessibilityText: Bool = false) -> Self {
        guard !accessibilityText, size.width >= 600 else { return .compact }
        return size.width >= 700 && size.width > size.height * 1.1 ? .split : .spacious
    }
}

private struct BeatCanvasSizeKey: EnvironmentKey {
    static let defaultValue = CGSize.zero
}

extension EnvironmentValues {
    var beatCanvasSize: CGSize {
        get { self[BeatCanvasSizeKey.self] }
        set { self[BeatCanvasSizeKey.self] = newValue }
    }
}

struct InvitationsHomeView: View {
    let onOpenConversation: (UUID) -> Void
    let onChooseBeat: () -> Void
    @EnvironmentObject private var auth: AuthStore
    @State private var activeBeat: ActiveBeat?
    @State private var error: String?
    @State private var loading = true

    var body: some View {
        NavigationStack {
            GeometryReader { canvas in
                ScrollView {
                    Group {
                        if loading { ProgressView("Getting your invitations…").padding(40) }
                        else if let beat = activeBeat?.beat {
                            InvitationBoardView(beat: beat, mode: .manage, onOpenConversation: onOpenConversation)
                        } else {
                            ContentUnavailableView {
                                Label("Start with today’s BEAT", systemImage: "sparkles")
                            } description: {
                                Text(error ?? "Choose what feels right today, then make an invitation.")
                            } actions: { Button("Go to Today", action: onChooseBeat).buttonStyle(BeatPrimaryButtonStyle()) }
                        }
                    }
                    .padding(22).frame(maxWidth: 1200)
                    .frame(maxWidth: .infinity)
                }
                .environment(\.beatCanvasSize, canvas.size)
                .refreshable { await load() }
            }
            .background(BeatTheme.paper).navigationTitle("Invitations")
            .navigationBarTitleDisplayMode(.inline)
            .task(id: auth.user?.id) { await load() }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
                Task { await load() }
            }
            .onReceive(Timer.publish(every: 30, on: .main, in: .common).autoconnect()) { _ in
                if let activeBeat, !activeBeat.isActive { self.activeBeat = nil }
            }
        }
    }
    private func load() async {
        guard let userID = auth.user?.id else { return }
        loading = true
        defer { loading = false }
        do { activeBeat = try await ActiveBeatRepository().fetch(userID: userID); error = nil }
        catch { self.error = error.localizedDescription }
    }
}
