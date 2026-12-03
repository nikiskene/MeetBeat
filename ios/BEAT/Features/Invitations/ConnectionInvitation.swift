import Foundation

struct ConnectionInvitation: Decodable, Identifiable, Sendable {
    let id: UUID
    let ownerID: UUID
    let beat: BeatOption
    let title: String
    let body: String
    let comforts: [String]
    let expiresAt: Date
    let displayName: String?
    let city: String?
    let isMine: Bool

    enum CodingKeys: String, CodingKey {
        case id, beat, title, body, comforts, city
        case ownerID = "owner_id", expiresAt = "expires_at"
        case displayName = "display_name", isMine = "is_mine"
    }
}

struct InvitationReply: Decodable, Identifiable, Sendable {
    let id: UUID
    let invitationID: UUID
    let responderID: UUID
    let note: String
    let status: String
    let matchID: UUID?
    let title: String
    let displayName: String?
    let otherUserID: UUID
    let isOwner: Bool
    let isOpen: Bool

    enum CodingKeys: String, CodingKey {
        case id, note, status, title
        case invitationID = "invitation_id", responderID = "responder_id"
        case matchID = "match_id", displayName = "display_name"
        case otherUserID = "other_user_id", isOwner = "is_owner", isOpen = "is_open"
    }
}

enum InvitationComfort {
    static let all = ["Quiet setting", "Direct communication", "Time to reply",
                      "Silence is welcome", "One-to-one"]
}

struct InvitationDraft: Sendable {
    var title = ""
    var body = ""
    var comforts: Set<String> = []
    var isValid: Bool {
        (5...100).contains(title.trimmingCharacters(in: .whitespacesAndNewlines).unicodeScalars.count)
        && (10...600).contains(body.trimmingCharacters(in: .whitespacesAndNewlines).unicodeScalars.count)
        && comforts.isSubset(of: Set(InvitationComfort.all))
    }
}
