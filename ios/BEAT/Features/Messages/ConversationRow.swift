import SwiftUI

struct ConversationRow: View {
    let conversation: Conversation

    var body: some View {
        HStack(spacing: 13) {
            avatar
            VStack(alignment: .leading, spacing: 4) {
                Text(conversation.displayName ?? String(localized: "profile.unknown"))
                    .font(.headline)
                Text(conversation.lastMessage ?? String(localized: "messages.start"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            if let count = conversation.unreadCount, count > 0 {
                Text("\(count)")
                    .font(.caption.bold())
                    .foregroundStyle(.white)
                    .padding(7)
                    .background(BeatTheme.accent)
                    .clipShape(Circle())
            }
        }
        .padding(.vertical, 7)
    }

    @ViewBuilder
    private var avatar: some View {
        if let url = conversation.avatarURL {
            AsyncImage(url: url) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                BeatTheme.accentLight.opacity(0.35)
            }
            .frame(width: 52, height: 52)
            .clipShape(Circle())
        } else {
            ZStack {
                Circle().fill(BeatTheme.accentLight.opacity(0.35))
                Text(conversation.displayName?.prefix(1).uppercased() ?? "?")
                    .foregroundStyle(BeatTheme.accent)
            }
            .frame(width: 52, height: 52)
        }
    }
}
