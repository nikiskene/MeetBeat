import SwiftUI

struct ReplyReportSheet: View {
    let reply: InvitationReply
    @Environment(\.dismiss) private var dismiss
    @State private var reason = ""
    @State private var busy = false
    @State private var error: String?
    private var valid: Bool {
        (5...500).contains(reason.trimmingCharacters(in: .whitespacesAndNewlines).unicodeScalars.count)
    }
    var body: some View {
        NavigationStack {
            Form {
                Section("Reply") { Text(reply.note) }
                Section("What should our team review?") {
                    TextField("Describe the issue", text: $reason, axis: .vertical).lineLimit(4...8)
                    Text("\(reason.unicodeScalars.count)/500").font(.caption)
                }
                if let error { Text(error).foregroundStyle(.red) }
            }
            .navigationTitle("Report reply")
            .interactiveDismissDisabled(busy)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() }.disabled(busy) }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Send report") { Task { await send() } }.disabled(busy || !valid)
                }
            }
        }
    }
    private func send() async {
        busy = true
        defer { busy = false }
        do {
            try await InvitationRepository().reportReply(id: reply.id, reason: reason)
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}
