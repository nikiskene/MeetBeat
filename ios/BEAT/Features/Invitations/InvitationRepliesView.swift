import SwiftUI

struct InvitationRepliesView: View {
    let replies: [InvitationReply]
    let onResolve: (InvitationReply, String) -> Void
    let onReport: (InvitationReply) -> Void
    let onBlock: (UUID) -> Void
    let onOpenConversation: (UUID) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Your invitation conversations").font(BeatFont.medium(24))
            Text("A reply starts with a shared intention. You decide what follows.").foregroundStyle(.secondary)
            if replies.isEmpty {
                ContentUnavailableView("No replies yet", systemImage: "bubble.left.and.bubble.right",
                    description: Text("Publish an invitation or reply to one that feels right."))
            }
            ForEach(replies) { reply in
                VStack(alignment: .leading, spacing: 12) {
                    Text(reply.title).font(.headline)
                    Text(reply.displayName ?? "BEAT member").font(.subheadline).foregroundStyle(.secondary)
                    Text(reply.note)
                    if reply.status == "accepted" {
                        Button("Open conversation") { onOpenConversation(reply.otherUserID) }
                            .buttonStyle(.borderedProminent)
                    } else if reply.status == "pending" && !reply.isOpen {
                        Text("Invitation closed. No conversation was opened.").font(.caption).foregroundStyle(.secondary)
                    } else if reply.status == "pending" {
                        if reply.isOwner {
                            ViewThatFits(in: .horizontal) {
                                HStack { actions(reply) }
                                VStack(alignment: .leading) { actions(reply) }
                            }
                        } else {
                            Text("Waiting for the host. There’s no rush.").font(.caption)
                            Button("Withdraw reply", role: .destructive) { onResolve(reply, "withdraw") }
                        }
                    } else {
                        Text(reply.status.capitalized).font(.caption).foregroundStyle(.secondary)
                    }
                }
                .padding(20).frame(maxWidth: .infinity, alignment: .leading)
                .background(BeatTheme.card).clipShape(RoundedRectangle(cornerRadius: 22))
                .contextMenu {
                    if reply.isOwner { Button("Report reply") { onReport(reply) } }
                    Button("Block this person", role: .destructive) { onBlock(reply.otherUserID) }
                }
            }
        }
    }

    @ViewBuilder private func actions(_ reply: InvitationReply) -> some View {
        Button("Accept & open conversation") { onResolve(reply, "accept") }.buttonStyle(.borderedProminent)
        Button("Decline") { onResolve(reply, "decline") }.buttonStyle(.bordered)
    }
}
