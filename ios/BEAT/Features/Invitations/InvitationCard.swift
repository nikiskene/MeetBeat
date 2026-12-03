import SwiftUI

struct InvitationCard: View {
    let invitation: ConnectionInvitation
    let hasReplied: Bool
    let onReply: () -> Void
    let onClose: () -> Void
    let onReport: () -> Void
    let onBlock: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label(invitation.beat.label, systemImage: "sparkles")
                    .foregroundStyle(BeatTheme.accent)
                Spacer()
                Menu {
                    if invitation.isMine {
                        Button("Close invitation", role: .destructive, action: onClose)
                    } else {
                        Button("Report invitation", action: onReport)
                        Button("Block this person", role: .destructive, action: onBlock)
                    }
                } label: { Image(systemName: "ellipsis.circle").padding(8) }
                .accessibilityLabel("Invitation actions")
            }
            Text(invitation.title).font(BeatFont.medium(24)).fixedSize(horizontal: false, vertical: true)
            Text(invitation.body).font(.body)
            if !invitation.comforts.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(invitation.comforts, id: \.self) { Text("· \($0)").font(.subheadline) }
                }.foregroundStyle(.secondary)
            }
            Divider()
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(invitation.isMine ? "Your invitation" : (invitation.displayName ?? "BEAT member"))
                        .font(.subheadline.weight(.medium))
                    if let city = invitation.city { Text(city).font(.caption).foregroundStyle(.secondary) }
                    Text("Closes \(invitation.expiresAt, style: .relative)").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if !invitation.isMine {
                    Button(hasReplied ? "Reply sent" : "That’s my kind of thing", action: onReply)
                        .buttonStyle(.borderedProminent).disabled(hasReplied)
                }
            }
        }
        .padding(22).background(BeatTheme.card)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(BeatTheme.border))
    }
}
