import SwiftUI
import Supabase

struct ConversationSafety: ViewModifier {
    let conversation: Conversation
    @Environment(\.dismiss) private var dismiss
    @State private var confirmBlock = false
    @State private var report = false
    @State private var details = ""
    @State private var result: String?
    @State private var busy = false

    func body(content: Content) -> some View {
        content.toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu("Safety", systemImage: "shield") {
                    Button("Report conversation") { report = true }
                    Button("Block this person", role: .destructive) { confirmBlock = true }
                }.disabled(busy)
            }
        }
        .confirmationDialog("Block this person?", isPresented: $confirmBlock, titleVisibility: .visible) {
            Button("Block", role: .destructive) { Task { await block() } }
        }
        .alert("Report conversation", isPresented: $report) {
            TextField("Describe what happened", text: $details)
            Button("Send report") { Task { await sendReport() } }
            Button("Cancel", role: .cancel) {}
        } message: { Text("Our moderation team will review your report.") }
        .alert("BEAT", isPresented: Binding(get: { result != nil }, set: { if !$0 { result = nil } })) {
            Button("OK") { result = nil }
        } message: { Text(result ?? "") }
    }

    private func block() async {
        busy = true
        defer { busy = false }
        do {
            try await InvitationRepository().block(userID: conversation.matchedUserID)
            dismiss()
        } catch { result = error.localizedDescription }
    }

    private func sendReport() async {
        busy = true
        defer { busy = false }
        do {
            try await SupabaseProvider.client.rpc("report_match_user", params: [
                "p_match_id": conversation.id.uuidString, "p_reason": "other", "p_details": details
            ]).execute()
            details = ""
            result = "Report submitted."
        } catch { result = error.localizedDescription }
    }
}
