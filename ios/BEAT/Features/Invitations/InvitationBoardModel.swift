import SwiftUI

@MainActor
final class InvitationBoardModel: ObservableObject {
    @Published var invitations: [ConnectionInvitation] = []
    @Published var replies: [InvitationReply] = []
    @Published var loading = false
    @Published var busy = false
    @Published var error: String?
    private let isPreview: Bool
    init(previewInvitations: [ConnectionInvitation]? = nil) {
        isPreview = previewInvitations != nil
        invitations = previewInvitations ?? []
    }
    private var generation = UUID()
    private let repository = InvitationRepository()

    func load(beat: BeatOption?) async {
        guard !isPreview else { return }
        let requestID = UUID()
        generation = requestID
        loading = true
        error = nil
        invitations = []
        replies = []
        defer { if generation == requestID { loading = false } }
        do {
            async let feed = repository.fetch(beat: beat)
            async let inbox = repository.replies()
            let result = try await (feed, inbox)
            guard generation == requestID else { return }
            (invitations, replies) = result
        } catch {
            guard generation == requestID else { return }
            self.error = "Invitations could not be loaded. \(error.localizedDescription)"
        }
    }

    func hasReplied(to id: UUID) -> Bool { replies.contains { $0.invitationID == id } }

    func close(_ invitation: ConnectionInvitation, beat: BeatOption?) async {
        await perform(beat: beat) { try await self.repository.close(id: invitation.id) }
    }

    func block(userID: UUID, beat: BeatOption?) async {
        await perform(beat: beat) { try await self.repository.block(userID: userID) }
    }

    func resolve(_ reply: InvitationReply, action: String, beat: BeatOption?) async {
        await perform(beat: beat) { try await self.repository.resolve(id: reply.id, action: action) }
    }

    private func perform(beat: BeatOption?, operation: () async throws -> Void) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        do { try await operation(); await load(beat: beat) }
        catch { self.error = error.localizedDescription }
    }
}
