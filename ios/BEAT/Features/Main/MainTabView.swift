import SwiftUI

struct MainTabView: View {
    @EnvironmentObject private var auth: AuthStore
    @AppStorage("beat.showBugReportFloater") private var showBugReportFloater = false
    @State private var selectedTab = AppTab.today
    @State private var conversationUserID: UUID?
    @State private var showAvatarInvitation = false
    @State private var checkedAvatarUserID: UUID?

    var body: some View {
        TabView(selection: $selectedTab) {
            TodayView(onOpenConversation: openConversation)
                .tabItem { Label("Today", systemImage: "sun.max") }.tag(AppTab.today)
            InvitationsHomeView(onOpenConversation: openConversation, onChooseBeat: { selectedTab = .today })
                .tabItem { Label("Invitations", systemImage: "paperplane") }.tag(AppTab.invitations)
            MessagesView(openWithUserID: $conversationUserID)
                .tabItem { Label("Conversations", systemImage: "bubble.left.and.bubble.right") }.tag(AppTab.messages)
            ProfileView()
                .tabItem { Label("You", systemImage: "person.crop.circle") }.tag(AppTab.profile)
        }
        .background(BeatTheme.paper)
        .overlay(alignment: .bottomTrailing) {
            if showBugReportFloater, let userID = auth.user?.id {
                FloatingBugReporter(userID: userID, currentScreen: String(describing: selectedTab))
                    .padding(.trailing, 18).padding(.bottom, 74)
            }
        }
        .task(id: auth.user?.id) { await inviteForMissingAvatar() }
        .sheet(isPresented: $showAvatarInvitation) {
            if let userID = auth.user?.id { AvatarChoiceSheet(userID: userID) { _ in } }
        }
    }
    private func openConversation(_ userID: UUID) {
        conversationUserID = userID
        selectedTab = .messages
    }
    private func inviteForMissingAvatar() async {
        guard let userID = auth.user?.id, checkedAvatarUserID != userID else { return }
        checkedAvatarUserID = userID
        let repository = ProfileRepository()
        guard let profile = try? await repository.fetchProfile(userID: userID) else { return }
        let photos = (try? await repository.fetchProfilePhotos(userID: userID)) ?? []
        let effectiveAvatarURL = profile.avatarURL ?? photos.first?.photoURL
        showAvatarInvitation = effectiveAvatarURL == nil
        if profile.avatarURL == nil, let fallbackURL = photos.first?.photoURL {
            try? await repository.updateAvatarURL(userID: userID, url: fallbackURL)
        }
    }
}

private enum AppTab: Hashable { case today, invitations, messages, profile }
