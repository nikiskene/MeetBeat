import Foundation
import Supabase

struct InvitationRepository: Sendable {
    private let client = SupabaseProvider.client

    func reportConversation(matchID: UUID, details: String) async throws {
        try await client.rpc("report_match_user", params: [
            "p_match_id": matchID.uuidString, "p_reason": "other", "p_details": details
        ]).execute()
    }

    func moderationReports() async throws -> [InvitationReport] {
        try await client.rpc("admin_invitation_reports").execute().value
    }

    func reviewReport(id: UUID, remove: Bool) async throws {
        try await client.rpc("review_invitation_report", params: ReviewParams(p_id: id, p_remove: remove))
            .execute()
    }

    func fetch(beat: BeatOption?) async throws -> [ConnectionInvitation] {
        try await client.rpc("get_connection_invitations", params: ["p_beat": beat?.rawValue])
            .execute().value
    }

    func replies() async throws -> [InvitationReply] {
        try await client.rpc("get_invitation_replies").execute().value
    }

    func publish(beat: BeatOption, draft: InvitationDraft) async throws {
        guard draft.isValid else { throw InvitationError.invalidDraft }
        try await client.rpc("publish_connection_invitation", params: PublishParams(
            p_beat: beat.rawValue, p_title: draft.title, p_body: draft.body,
            p_comforts: draft.comforts.sorted()
        )).execute()
    }

    func reply(id: UUID, note: String) async throws {
        try await client.rpc("reply_to_invitation", params: ["p_id": id.uuidString, "p_note": note])
            .execute()
    }

    func resolve(id: UUID, action: String) async throws {
        try await client.rpc("resolve_invitation_reply", params: ["p_id": id.uuidString, "p_action": action])
            .execute()
    }

    func close(id: UUID) async throws {
        try await client.rpc("close_connection_invitation", params: ["p_id": id.uuidString]).execute()
    }

    func report(id: UUID, reason: String) async throws {
        try await client.rpc("report_connection_invitation", params: ["p_id": id.uuidString, "p_reason": reason])
            .execute()
    }

    func reportReply(id: UUID, reason: String) async throws {
        try await client.rpc("report_invitation_reply", params: ["p_id": id.uuidString, "p_reason": reason])
            .execute()
    }

    func block(userID: UUID) async throws {
        try await client.rpc("block_user", params: ["p_target_user_id": userID.uuidString]).execute()
    }
}

private struct PublishParams: Encodable {
    let p_beat: String
    let p_title: String
    let p_body: String
    let p_comforts: [String]
}

private enum InvitationError: LocalizedError {
    case invalidDraft
    var errorDescription: String? { "Add an invitation title (5–100 characters) and details (10–600 characters)." }
}

struct InvitationReport: Decodable, Identifiable, Sendable {
    let id: UUID
    let title: String
    let body: String
    let reason: String
}

private struct ReviewParams: Encodable {
    let p_id: UUID
    let p_remove: Bool
}
