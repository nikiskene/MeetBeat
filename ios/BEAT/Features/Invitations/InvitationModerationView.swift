import SwiftUI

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
            reports = try await InvitationRepository().moderationReports()
            error = nil
        } catch { self.error = error.localizedDescription }
    }

    private func review(_ report: InvitationReport, remove: Bool) async {
        busy = true
        defer { busy = false }
        do {
            try await InvitationRepository().reviewReport(id: report.id, remove: remove)
            await load()
        } catch { self.error = error.localizedDescription }
    }
}

