import SwiftUI

struct MessagesView: View {
    @Binding var openWithUserID: UUID?
    @EnvironmentObject private var auth: AuthStore
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var conversations: [Conversation] = []
    @State private var selectedConversation: Conversation?
    @State private var drafts: [UUID: String] = [:]
    @State private var isLoading = true
    @State private var errorMessage: String?
    private let repository = MessageRepository()

    var body: some View {
        NavigationStack {
            GeometryReader { canvas in
                let isWide = BeatCanvasMode.resolve(canvas.size, accessibilityText: textSize.isAccessibilitySize) == .split
                Group {
                    if isWide {
                        HStack(spacing: 0) {
                            inbox.frame(width: max(260, min(340, canvas.size.width * 0.34)))
                            Divider()
                            if let conversation = selectedConversation {
                                VStack(spacing: 0) {
                                    Text(conversation.displayName ?? "Your conversation")
                                        .font(.title2.weight(.bold)).padding(18)
                                    Divider()
                                    thread(conversation)
                                }.frame(maxWidth: .infinity)
                            } else {
                                ContentUnavailableView("A little conversation can go a long way.", systemImage: "bubble.left.and.bubble.right",
                                    description: Text("Choose a conversation. Your shared intention stays at the start."))
                                    .frame(maxWidth: .infinity)
                            }
                        }
                    } else { inbox }
                }
                .navigationDestination(item: navigationSelection(isWide: isWide)) { thread($0) }
            }
            .background(BeatTheme.paper).navigationTitle("Conversations")
            .navigationBarTitleDisplayMode(.inline)
            .task(id: auth.user?.id) { await load(openUserID: openWithUserID); openWithUserID = nil }
            .onChange(of: openWithUserID) { _, userID in
                guard let userID else { return }
                Task { await load(openUserID: userID); openWithUserID = nil }
            }
        }
    }

    @ViewBuilder private var inbox: some View {
        if isLoading { ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity) }
        else if let errorMessage {
            ContentUnavailableView {
                Label("Couldn’t load conversations", systemImage: "wifi.exclamationmark")
            } description: { Text(errorMessage) } actions: { Button("Try again") { Task { await load(openUserID: nil) } } }
        } else if conversations.isEmpty {
            ContentUnavailableView("Good conversations start somewhere.", systemImage: "bubble.left.and.bubble.right",
                description: Text("Accept an invitation reply to make room for a conversation."))
        } else {
            List(conversations) { conversation in
                Button { selectedConversation = conversation } label: { ConversationRow(conversation: conversation) }
                    .buttonStyle(.plain)
                    .listRowSeparator(.hidden)
                    .listRowBackground(selectedConversation?.id == conversation.id ? BeatTheme.accent.opacity(0.06) : BeatTheme.card)
            }
            .listStyle(.insetGrouped).scrollContentBackground(.hidden)
            .refreshable { await load(openUserID: nil) }
        }
    }

    private func navigationSelection(isWide: Bool) -> Binding<Conversation?> {
        Binding(get: { isWide ? nil : selectedConversation }, set: { if !isWide { selectedConversation = $0 } })
    }
    private func thread(_ conversation: Conversation) -> some View {
        ThreadView(conversation: conversation, draft: Binding(
            get: { drafts[conversation.id, default: ""] }, set: { drafts[conversation.id] = $0 }
        )).id(conversation.id)
    }
    private func load(openUserID: UUID?) async {
        isLoading = true
        errorMessage = nil
        do {
            conversations = try await repository.fetchConversations()
            if let openUserID { selectedConversation = conversations.first { $0.matchedUserID == openUserID } }
            else if let selectedConversation, !conversations.contains(where: { $0.id == selectedConversation.id }) {
                self.selectedConversation = nil
            }
        } catch { errorMessage = error.localizedDescription }
        isLoading = false
    }
}
