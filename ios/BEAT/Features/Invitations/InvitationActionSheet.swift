import SwiftUI

enum InvitationAction: String, Identifiable {
    case reply, report
    var id: String { rawValue }
}

struct InvitationActionSheet: View {
    let invitation: ConnectionInvitation
    let action: InvitationAction
    let onSaved: () async -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var note = ""
    @State private var busy = false
    @State private var error: String?
    private var valid: Bool {
        let count = note.trimmingCharacters(in: .whitespacesAndNewlines).unicodeScalars.count
        return (5...(action == .reply ? 300 : 500)).contains(count)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(invitation.title) {
                    TextField(action == .reply ? "What appeals to you about this invitation?" : "What should our team review?",
                              text: $note, axis: .vertical).lineLimit(4...8)
                    Text("\(note.unicodeScalars.count)/\(action == .reply ? 300 : 500)")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Text(action == .reply
                     ? "This sends one reply. The host chooses whether to open a conversation. There is no expectation of romance or an immediate response."
                     : "Your report is private and will be available to the moderation team.")
                if let error { Text(error).foregroundStyle(.red) }
            }
            .navigationTitle(action == .reply ? "Reply to invitation" : "Report invitation")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(busy)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.disabled(busy) }
                ToolbarItem(placement: .confirmationAction) {
                    Button(busy ? "Sending…" : "Send") { Task { await send() } }.disabled(busy || !valid)
                }
            }
        }
    }

    private func send() async {
        busy = true
        defer { busy = false }
        do {
            let repository = InvitationRepository()
            if action == .reply { try await repository.reply(id: invitation.id, note: note) }
            else { try await repository.report(id: invitation.id, reason: note) }
            await onSaved()
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}
