import SwiftUI

enum InvitationBoardMode { case discover, manage }

struct InvitationBoardView: View {
    let mode: InvitationBoardMode
    let beat: BeatOption
    let onOpenConversation: (UUID) -> Void
    @EnvironmentObject private var auth: AuthStore
    @StateObject private var model: InvitationBoardModel
    @State private var focusedID: UUID?
    @State private var compose = false
    @State private var showingReplies = false
    @State private var allBeats = false
    @State private var selection: ConnectionInvitation?
    @State private var action: InvitationAction?
    @State private var blockingUserID: UUID?
    @State private var reportedReply: InvitationReply?
    private var filter: BeatOption? { allBeats ? nil : beat }

    init(beat: BeatOption, mode: InvitationBoardMode = .discover,
         previewInvitations: [ConnectionInvitation]? = nil, onOpenConversation: @escaping (UUID) -> Void) {
        self.beat = beat
        self.mode = mode
        _allBeats = State(initialValue: previewInvitations != nil)
        self.onOpenConversation = onOpenConversation
        _model = StateObject(wrappedValue: InvitationBoardModel(previewInvitations: previewInvitations))
    }
    private var visibleInvitations: [ConnectionInvitation] {
        mode == .manage ? model.invitations.filter(\.isMine) : model.invitations
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            InvitationHero(isManaging: mode == .manage) { compose = true }
            if mode == .manage {
                Picker("View", selection: $showingReplies) {
                    Text("Your invitations").tag(false)
                    Text("Replies").tag(true)
                }.pickerStyle(.segmented).padding(.vertical, 4)
            }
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
                if mode == .discover {
                    HStack {
                        Text("Open invitations").font(.headline)
                        Spacer()
                        Picker("Invitation filter", selection: $allBeats) {
                            Text(beat.label).tag(false)
                            Text("All BEATs").tag(true)
                        }.pickerStyle(.menu).frame(minHeight: 44)
                    }
                    Text("Nearby, within both people’s distance preferences.")
                        .font(.caption).foregroundStyle(BeatTheme.muted)
                }
                if visibleInvitations.isEmpty {
                    InvitationEmptyState(isManaging: mode == .manage) { compose = true }
                }
                InvitationGallery(invitations: visibleInvitations, replies: model.replies, focusedID: $focusedID,
                    onReply: { selection = $0; action = .reply },
                    onClose: { invitation in Task { await model.close(invitation, beat: filter) } },
                    onReport: { selection = $0; action = .report },
                    onBlock: { blockingUserID = $0.ownerID })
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
