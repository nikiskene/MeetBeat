import SwiftUI
import Supabase

struct InvitationModerationView: View {
    @State private var reports: [InvitationReport] = []
    @State private var error: String?
    @State private var busy = false

    var body: some View {
        List {
            if let error {
                Text(error).foregroundStyle(.red)
                Button("Retry") { Task { await load() } }
            }
            if reports.isEmpty && error == nil { Text("No pending invitation reports.") }
            ForEach(reports) { report in
                VStack(alignment: .leading, spacing: 12) {
                    Text(report.title).font(.headline)
                    Text(report.body)
                    Text("Report: \(report.reason)").foregroundStyle(.secondary)
                    Button("Remove reported content", role: .destructive) { Task { await review(report, remove: true) } }
                    Button("Reviewed — keep content") { Task { await review(report, remove: false) } }
                }.padding(.vertical, 10)
            }
        }
        .disabled(busy)
        .navigationTitle("Invitation reports")
        .task { await load() }
        .refreshable { await load() }
    }

    private func load() async {
        do {
            reports = try await SupabaseProvider.client.rpc("admin_invitation_reports").execute().value
            error = nil
        } catch { self.error = error.localizedDescription }
    }

    private func review(_ report: InvitationReport, remove: Bool) async {
        busy = true
        defer { busy = false }
        do {
            try await SupabaseProvider.client.rpc("review_invitation_report", params: ReviewParams(
                p_id: report.id, p_remove: remove
            )).execute()
            await load()
        } catch { self.error = error.localizedDescription }
    }
}

private struct InvitationReport: Decodable, Identifiable {
    let id: UUID
    let title: String
    let body: String
    let reason: String
}

private struct ReviewParams: Encodable {
    let p_id: UUID
    let p_remove: Bool
}
