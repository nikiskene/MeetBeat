# BEAT: Find your people, on your terms

## Implemented behavior

The native Today screen now opens an invitation board after mood selection. Invitations lead with an activity, description, optional communication preferences, first name and city. There are no photo rankings, likes, or swipes in this flow. Each person has one open invitation, expiring 24 hours after publication; publishing a replacement closes the old one.

The feed uses a shared BEAT and both members' distance limits. Members can explore other BEATs. It includes adults with active, unbanned accounts and excludes blocks in either direction. Native settings expose distance and wheel choices; old dating filters remain in the database for web compatibility but do not constrain invitations. Gender is optional, and relationship intention is no longer requested in the native profile.

A member sends one short reply to an invitation. The host can accept or decline; the respondent can withdraw a pending reply. A conversation is created only after acceptance, using the existing matches and messaging infrastructure. Acceptance retries reuse the existing conversation. Ended connections are not silently reactivated. Closing or expiring an invitation prevents subsequent acceptance but does not erase existing conversations.

Invitation actions include reporting and blocking. Hosts can long-press replies to report or block before accepting. Existing conversations gain visible Safety actions. Admin Dashboard → Invitation reports provides a private queue and remove/keep actions for reported content.

The message-send RPC also enforces active adult accounts, bans, blocks and ended connections, preserving its existing API shape.

The invitation grid adapts to available width, including expanded displays. This is responsive layout implementation, not a claim of device-specific iPhone Duo validation.

## Validation performed

- 46 automated database checks on PGlite's PostgreSQL engine with a minimal legacy-schema fixture: authorization, minors, bans, blocks, distance, expiry, consent, report privacy, moderation, repeated actions and ended conversations.
- Swift syntax parsing of the new feature and selected modified screens, Xcode source-reference integrity, and 200-line limits.
- Existing web TypeScript check and production build.
- Added XCTest draft-validation cases and a GitHub Actions macOS `build-for-testing` job.

The Linux workspace has no Xcode/iOS SDK. The published native source subsequently compiled successfully on the macOS CI runner and its XCTest suite passed on an iPhone simulator (run 47103594938). Real-device layout, live Supabase integration, signing and upload remain pending. A parsed source file alone is not a successful Xcode build. No production migration or TestFlight upload was performed.

## Integration order

1. Review and rehearse the four `20261203` SQL migrations on a staging copy of the real backend. The test fixture is not a production schema verification. Confirm the existing `matches` table supports UUID ID defaults, `user1_id`, `user2_id`, `created_at`, and `unmatched_at`; existing matching/message RPCs must recognize accepted invitation pairs. Confirm `block_user` and `report_match_user` exist and `user_roles` contains the correct admin/super_admin assignments. New moderation and the native admin gate use `can_moderate_invitations`, independently of the documented broken legacy `is_super_admin` RPC.
2. Apply the four migrations in timestamp order. Do not blindly replay unrelated historical migrations. Deploy the migrations before distributing the native update; no legacy-discovery fallback hides a missing invitation backend.
3. Open `ios/BEAT.xcodeproj` with the locally configured `ios/Config/Secrets.xcconfig`. Run the BEAT test target on a simulator. Do not commit credentials. Alternatively regenerate with `xcodegen generate` using `ios/project.yml` after preserving signing configuration.
4. Exercise the two-account scenario below on staging. Inspect compact and expanded layouts, dark mode, VoiceOver and large text. Verify on supported iPhone Duo runtimes/hardware before claiming support.
5. Choose a build number greater than the latest uploaded build; archive, validate and upload through Xcode. The repository's historical build number is not authoritative. Install through TestFlight and repeat the core scenario.
6. Capture actual app screens for every screenshot size/localization that contains assets, especially the previously rejected 6.5-inch set in Media Manager. Old promotional imagery can remain in another size even after the visible set is fixed. Resolve processing errors before resubmission.

## Two-account acceptance scenario

- A and B have adult profiles with nearby coordinates. A publishes Quiet Coffee with Silence is welcome. B discovers its text without photo selection and sends a specific reply.
- Before A accepts, no new conversation exists. A sees the request in Replies; B sees Waiting for the host. A accepts, and both can open the same existing message thread through Replies.
- Verify decline, withdrawal, expiry and replacement all prevent acceptance. Block in either direction and verify the invitation/reply disappears. Do not accept a reply from an ended connection.
- Report an invitation as B; report a reply as A. A non-admin cannot read reports. An admin can review/remove content without removing the wrong person's invitation.
- Refresh location and distance preferences and confirm both people's limits are applied. An account without location receives a clear empty state and can still publish its own invitation.

## App Review demonstration

Supply two working review accounts with complete profiles and compatible staging/production locations, a live invitation and enough realistic content to exercise the flow. Explain what changed in this build: shared-intention invitations, optional communication comfort, context-specific replies and explicit host consent before messaging. Describe observed behavior, without promising approval or representing the product as a medical service.

Suggested screenshot sequence: Today mood selection; invitation board; invitation details and comfort preferences; replying to an activity; host accepting a reply; conversation with Safety controls. Splash, login, and marketing-only screens should not dominate the set.
