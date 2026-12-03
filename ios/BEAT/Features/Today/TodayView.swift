import SwiftUI

struct TodayView: View {
    let onOpenConversation: (UUID) -> Void
    @EnvironmentObject private var auth: AuthStore
    @ObservedObject private var content = ContentService.shared
    @State private var activeBeat: ActiveBeat?
    @State private var selectedIndex = 0
    @State private var isMoving = false
    @State private var isEditing = false
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var enabledOptions = BeatOption.allCases

    var body: some View {
        NavigationStack {
            GeometryReader { canvas in
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if showWheel {
                        Text("What feels like you today?")
                            .font(.system(.largeTitle, design: .rounded).weight(.bold))
                            .foregroundStyle(BeatTheme.ink)
                        Text(content.text("wheel.instruction", fallback: "Spin, scroll or use the arrows to explore."))
                            .font(BeatFont.regular(14)).foregroundStyle(.secondary)
                        MoodWheel(
                            options: enabledOptions,
                            selectedIndex: $selectedIndex,
                            isMoving: $isMoving,
                            isSaving: isSaving,
                            onConfirm: { Task { await confirmBeat() } }
                        )
                    } else if let activeBeat {
                        MoodChip(beat: activeBeat.beat) { isEditing = true }
                        InvitationBoardView(
                            beat: activeBeat.beat,
                            onOpenConversation: onOpenConversation
                        )
                    }
                    if let errorMessage {
                        Text(errorMessage).font(.footnote).foregroundStyle(.red)
                    }
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 24)
                .frame(maxWidth: 1200).frame(maxWidth: .infinity)
            }
            .environment(\.beatCanvasSize, canvas.size)
            }
            .background(BeatTheme.paper)
            .navigationTitle("Today")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .principal) { BeatBrand() } }
            .task(id: auth.user?.id) { await load() }
            .onReceive(Timer.publish(every: 30, on: .main, in: .common).autoconnect()) { _ in
                if let activeBeat, !activeBeat.isActive { self.activeBeat = nil }
            }
            .onReceive(NotificationCenter.default.publisher(for: .beatWheelSettingsChanged)) { _ in
                Task { await loadOptions() }
            }
        }
    }

    private var showWheel: Bool { activeBeat == nil || isEditing }
    private func load() async {
        guard let userID = auth.user?.id else { return }
        activeBeat = ActiveBeatCache.load()
        await loadOptions()
        do { activeBeat = try await ActiveBeatRepository().fetch(userID: userID) }
        catch { errorMessage = "Your current BEAT could not be refreshed. Please try again." }
    }

    private func loadOptions() async {
        guard let userID = auth.user?.id,
              let settings = try? await SettingsRepository().fetchSettings(userID: userID)
        else { return }
        let values = BeatWheelSettings.normalized(settings.moodWheelOptions)
        enabledOptions = values.compactMap(BeatOption.init(rawValue:))
        selectedIndex = min(selectedIndex, max(enabledOptions.count - 1, 0))
    }

    private func confirmBeat() async {
        guard let userID = auth.user?.id, enabledOptions.indices.contains(selectedIndex) else { return }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        do {
            activeBeat = try await ActiveBeatRepository().select(
                userID: userID,
                beat: enabledOptions[selectedIndex]
            )
            isEditing = false
        } catch {
            errorMessage = "Your BEAT was not saved. Check your connection and try again."
        }
    }
}
