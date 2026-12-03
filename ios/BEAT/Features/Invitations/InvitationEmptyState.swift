import SwiftUI

struct InvitationEmptyState: View {
    let isManaging: Bool
    let onCompose: () -> Void
    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "sparkles")
                .font(.system(size: 30, weight: .medium)).foregroundStyle(BeatTheme.accent)
                .frame(width: 76, height: 76).background(BeatTheme.accent.opacity(0.08)).clipShape(Circle())
            Text(isManaging ? "Your kind of company\nstarts with you." : "Be the first to\nmake room for connection.")
                .font(.system(.title2, design: .rounded).weight(.bold))
                .multilineTextAlignment(.center).foregroundStyle(BeatTheme.ink)
            Text(isManaging ? "Share something you’d enjoy today. The right people can reply."
                 : "Try all BEATs, check your distance settings, or share an invitation of your own.")
                .font(.subheadline).multilineTextAlignment(.center).foregroundStyle(BeatTheme.muted)
            Button("Make an invitation", action: onCompose).font(.headline).frame(minHeight: 44)
        }
        .padding(28).frame(maxWidth: .infinity).background(BeatTheme.card)
        .clipShape(RoundedRectangle(cornerRadius: 26))
        .overlay(RoundedRectangle(cornerRadius: 26).stroke(BeatTheme.border))
    }
}
