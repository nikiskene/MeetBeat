import SwiftUI

struct InvitationCard: View {
    let invitation: ConnectionInvitation
    let hasReplied: Bool
    let onReply: () -> Void
    let onClose: () -> Void
    let onReport: () -> Void
    let onBlock: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Capsule().fill(invitation.beat.color).frame(width: 38, height: 5)
            HStack(spacing: 10) {
                Label(invitation.beat.label, systemImage: invitation.beat.symbol)
                    .font(.caption.weight(.semibold)).foregroundStyle(invitation.beat.color)
                    .padding(.horizontal, 12).padding(.vertical, 9)
                    .background(invitation.beat.color.opacity(0.09)).clipShape(Capsule())
                Spacer(minLength: 0)
                if invitation.isMine { Text("YOURS").font(.caption2.weight(.bold)).tracking(1).foregroundStyle(BeatTheme.muted) }
                Menu {
                    if invitation.isMine {
                        Button("Close invitation", role: .destructive, action: onClose)
                    } else {
                        Button("Report invitation", action: onReport)
                        Button("Block this person", role: .destructive, action: onBlock)
                    }
                } label: {
                    Image(systemName: "ellipsis").font(.body.weight(.bold))
                        .foregroundStyle(BeatTheme.muted).frame(minWidth: 44, minHeight: 44)
                }.accessibilityLabel("Invitation actions")
            }
            Text(invitation.title).font(.system(.title2, design: .rounded).weight(.bold))
                .foregroundStyle(BeatTheme.ink).fixedSize(horizontal: false, vertical: true)
            Text(invitation.body).font(.body).foregroundStyle(BeatTheme.muted).lineSpacing(4)
            if !invitation.comforts.isEmpty {
                ComfortFlow {
                    ForEach(invitation.comforts, id: \.self) { ComfortTag(title: $0) }
                }
            }
            Rectangle().fill(BeatTheme.border).frame(height: 1)
            HStack(spacing: 12) {
                Text(String((invitation.displayName ?? "B").prefix(1)).uppercased())
                    .font(.subheadline.weight(.bold)).foregroundStyle(invitation.beat.color)
                    .frame(width: 38, height: 38).background(invitation.beat.color.opacity(0.09)).clipShape(Circle())
                VStack(alignment: .leading, spacing: 4) {
                    Text(invitation.isMine ? "Your invitation" : (invitation.displayName ?? "BEAT member"))
                        .font(.subheadline.weight(.semibold)).foregroundStyle(BeatTheme.ink)
                    HStack(spacing: 4) {
                        if let city = invitation.city { Text(city); Text("·") }
                        Text("Closes \(invitation.expiresAt, style: .relative)")
                    }.font(.caption).foregroundStyle(BeatTheme.muted)
                }
                Spacer(minLength: 0)
            }
            if !invitation.isMine {
                Button(action: onReply) {
                    Label(hasReplied ? "Reply sent" : "That’s my kind of thing", systemImage: hasReplied ? "checkmark" : "arrow.up.right")
                }.buttonStyle(BeatPrimaryButtonStyle()).disabled(hasReplied)
            }
        }
        .padding(24)
        .background {
            LinearGradient(colors: [invitation.beat.color.opacity(0.10), BeatTheme.card],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        }
        .clipShape(RoundedRectangle(cornerRadius: 30))
        .overlay(RoundedRectangle(cornerRadius: 30).stroke(invitation.beat.color.opacity(0.18)))
        .shadow(color: BeatTheme.brandDark.opacity(0.035), radius: 16, y: 6)
    }
}
