import SwiftUI

struct InvitationBoardView: View {
    let beat: BeatOption
    let onOpenConversation: (UUID) -> Void
    @EnvironmentObject private var auth: AuthStore
    @StateObject private var model = InvitationBoardModel()
    @State private var compose = false
    @State private var showingReplies = false
    @State private var allBeats = false
    @State private var selection: ConnectionInvitation?
    @State private var action: InvitationAction?
    @State private var blockingUserID: UUID?
    @State private var reportedReply: InvitationReply?
    private var filter: BeatOption? { allBeats ? nil : beat }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Find your people. On your terms.").font(BeatFont.light(30))
            Text("Start with something you’d enjoy sharing. Friendship, company, a spark—let the connection find its own shape.")
                .foregroundStyle(.secondary)
            Button("Make today’s invitation") { compose = true }
                .buttonStyle(.borderedProminent)
            Picker("View", selection: $showingReplies) {
                Text("Invitations").tag(false)
                Text("Replies").tag(true)
            }.pickerStyle(.segmented)
            if let error = model.error {
                Text(error).foregroundStyle(.red)
                Button("Try again") { Task { await model.load(beat: filter) } }
            }
            if model.loading { ProgressView("Finding shared intentions…") }
            else if showingReplies {
                InvitationRepliesView(replies: model.replies, onResolve: { reply, action in
                    Task { await model.resolve(reply, action: action, beat: filter) }
                }, onReport: { reportedReply = $0 }, onBlock: { blockingUserID = $0 },
                onOpenConversation: onOpenConversation)
            } else {
                Toggle("Explore every kind of BEAT", isOn: $allBeats)
                Text("Nearby invitations within both people’s distance settings. Yours appears first. No photo ranking or swiping.")
                    .font(.caption).foregroundStyle(.secondary)
                if model.invitations.isEmpty {
                    ContentUnavailableView("Make room for your kind of connection", systemImage: "sparkles",
                        description: Text("No invitations nearby yet. Publish yours, try all BEATs, or check your location and distance settings."))
                }
                // Adaptive columns use available space on expanded displays; no device-name checks.
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 260), alignment: .top)], spacing: 18) {
                    ForEach(model.invitations) { invitation in
                        InvitationCard(invitation: invitation, hasReplied: model.hasReplied(to: invitation.id),
                            onReply: { selection = invitation; action = .reply },
                            onClose: { Task { await model.close(invitation, beat: filter) } },
                            onReport: { selection = invitation; action = .report },
                            onBlock: { blockingUserID = invitation.ownerID })
                    }
                }
            }
        }
        .disabled(model.busy)
        .task(id: "\(auth.user?.id.uuidString ?? "")-\(filter?.rawValue ?? "all")") {
            await model.load(beat: filter)
        }
        .onReceive(Timer.publish(every: 60, on: .main, in: .common).autoconnect()) { _ in
            Task { await model.load(beat: filter) }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            Task { await model.load(beat: filter) }
        }
        .sheet(isPresented: $compose) {
            InvitationComposer(beat: beat) { await model.load(beat: filter) }
        }
        .sheet(item: $action) { action in
            if let selection {
                InvitationActionSheet(invitation: selection, action: action) { await model.load(beat: filter) }
            }
        }
        .sheet(item: $reportedReply) { reply in
            ReplyReportSheet(reply: reply)
        }
        .confirmationDialog("Block this person?", isPresented: Binding(
            get: { blockingUserID != nil }, set: { if !$0 { blockingUserID = nil } }
        ), titleVisibility: .visible) {
            Button("Block", role: .destructive) {
                if let userID = blockingUserID { Task { await model.block(userID: userID, beat: filter) } }
                blockingUserID = nil
            }
            Button("Cancel", role: .cancel) { blockingUserID = nil }
        } message: { Text("Their invitations and replies will no longer be shown to you.") }
    }
}
