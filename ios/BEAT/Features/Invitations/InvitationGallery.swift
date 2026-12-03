import SwiftUI

struct InvitationGallery: View {
    let invitations: [ConnectionInvitation]
    let replies: [InvitationReply]
    @Binding var focusedID: UUID?
    let onReply: (ConnectionInvitation) -> Void
    let onClose: (ConnectionInvitation) -> Void
    let onReport: (ConnectionInvitation) -> Void
    let onBlock: (ConnectionInvitation) -> Void
    @Environment(\.beatCanvasSize) private var canvas
    @Environment(\.dynamicTypeSize) private var textSize
    private var mode: BeatCanvasMode { .resolve(canvas, accessibilityText: textSize.isAccessibilitySize) }
    private var focused: ConnectionInvitation? {
        invitations.first { $0.id == focusedID } ?? invitations.first
    }

    var body: some View {
        Group {
            if mode == .split, let focused {
                HStack(alignment: .top, spacing: 24) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("FIND YOUR WAVELENGTH").font(.caption2.weight(.bold)).tracking(1.3)
                            .foregroundStyle(BeatTheme.muted).padding(.bottom, 6)
                        ForEach(invitations) { invitation in
                            selectionRow(invitation, selected: invitation.id == focused.id)
                        }
                    }.frame(width: max(230, min(320, canvas.width * 0.32)))
                    VStack(alignment: .leading, spacing: 16) {
                        card(focused)
                        Label("A shared intention. No fixed script.", systemImage: "bubble.left.and.bubble.right")
                            .font(.subheadline).foregroundStyle(BeatTheme.muted).padding(.horizontal, 4)
                    }.frame(maxWidth: .infinity)
                }
            } else {
                LazyVGrid(columns: mode == .spacious
                          ? [GridItem(.flexible(), alignment: .top), GridItem(.flexible(), alignment: .top)]
                          : [GridItem(.flexible())], spacing: 20) {
                    ForEach(invitations) { card($0) }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("invitation.gallery.\(String(describing: mode))")
    }
    private func card(_ invitation: ConnectionInvitation) -> some View {
        InvitationCard(invitation: invitation, hasReplied: replies.contains { $0.invitationID == invitation.id },
            onReply: { onReply(invitation) }, onClose: { onClose(invitation) },
            onReport: { onReport(invitation) }, onBlock: { onBlock(invitation) })
    }
    private func selectionRow(_ invitation: ConnectionInvitation, selected: Bool) -> some View {
        Button { focusedID = invitation.id } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: invitation.beat.symbol).foregroundStyle(invitation.beat.color)
                    .frame(width: 32, height: 32).background(invitation.beat.color.opacity(0.08)).clipShape(Circle())
                VStack(alignment: .leading, spacing: 7) {
                    Text(invitation.title).font(.headline).foregroundStyle(BeatTheme.ink)
                        .multilineTextAlignment(.leading).lineLimit(3)
                    Text(invitation.isMine ? "Your invitation" : (invitation.displayName ?? "BEAT member"))
                        .font(.caption).foregroundStyle(BeatTheme.muted)
                }
                Spacer(minLength: 0)
            }.padding(16).frame(maxWidth: .infinity, minHeight: 76, alignment: .leading)
                .background(selected ? BeatTheme.accent.opacity(0.09) : BeatTheme.card)
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(selected ? BeatTheme.accent : BeatTheme.border))
        }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
    }
}
