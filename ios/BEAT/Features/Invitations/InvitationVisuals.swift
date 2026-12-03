import SwiftUI

extension BeatOption {
    var symbol: String {
        switch self {
        case .coffee: "cup.and.saucer"
        case .deepTalk, .philosophy: "bubble.left.and.bubble.right"
        case .quietTime: "moon.stars"
        case .dreamyWalk, .outside: "leaf"
        case .adventure, .unforgettable: "sun.max"
        case .laugh: "face.smiling"
        case .flirt: "sparkles"
        case .create: "paintbrush.pointed"
        case .museum: "building.columns"
        case .playlist: "music.note"
        }
    }
    var color: Color {
        switch self {
        case .coffee, .laugh, .unforgettable:
            Color.adaptive(light: 0xA7442C, dark: 0xF1B194)
        case .outside, .dreamyWalk, .adventure:
            Color.adaptive(light: 0x22705B, dark: 0x8ED6BB)
        case .create, .museum, .deepTalk:
            Color.adaptive(light: 0x7B4396, dark: 0xD6ADF1)
        default: BeatTheme.accent
        }
    }
}

struct BeatPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 54)
            .foregroundStyle(BeatTheme.primaryActionText)
            .background(BeatTheme.primaryAction.opacity(enabled ? 1 : 0.45))
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

struct MoodChip: View {
    let beat: BeatOption
    let onChange: () -> Void
    var body: some View {
        Button(action: onChange) {
            HStack(spacing: 10) {
                Image(systemName: beat.symbol).font(.body.weight(.semibold))
                Text(beat.label).font(.subheadline.weight(.semibold))
                Text("today").font(.subheadline).foregroundStyle(BeatTheme.muted)
                Spacer(minLength: 4)
                Image(systemName: "chevron.down").font(.caption.weight(.bold))
            }
            .foregroundStyle(beat.color)
            .padding(.horizontal, 16).frame(minHeight: 48)
            .background(beat.color.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }.buttonStyle(.plain)
        .accessibilityLabel("Today’s BEAT: \(beat.label). Change BEAT")
    }
}

struct ComfortTag: View {
    let title: String
    var body: some View {
        Text(title).font(.caption.weight(.medium))
            .foregroundStyle(BeatTheme.muted)
            .padding(.horizontal, 11).padding(.vertical, 7)
            .background(BeatTheme.surface)
            .clipShape(Capsule())
    }
}

struct BeatBrand: View {
    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 7) {
                Image(systemName: "waveform").foregroundStyle(BeatTheme.accent)
                Text("BEAT").font(.subheadline.weight(.heavy)).tracking(3)
            }.fixedSize()
            Image(systemName: "waveform").foregroundStyle(BeatTheme.accent)
        }.accessibilityLabel("BEAT")
    }
}

struct InvitationHero: View {
    let isManaging: Bool
    let onCompose: () -> Void
    @Environment(\.beatCanvasSize) private var canvas
    @Environment(\.dynamicTypeSize) private var textSize
    private var isCompact: Bool {
        BeatCanvasMode.resolve(canvas, accessibilityText: textSize.isAccessibilitySize) == .compact
    }
    var body: some View {
        Group {
            if isCompact { VStack(alignment: .leading, spacing: 26) { copy; action } }
            else {
                HStack(alignment: .bottom, spacing: 32) {
                    copy.frame(maxWidth: .infinity, alignment: .leading)
                    action.frame(width: 245)
                }
            }
        }
        .padding(26)
        .background {
            ZStack(alignment: .topTrailing) {
                BeatTheme.brandDark
                Circle().stroke(.white.opacity(0.08), lineWidth: 32)
                    .frame(width: 210, height: 210).offset(x: 90, y: -90)
                Circle().fill(Color(hex: 0xA69AFF).opacity(0.12))
                    .frame(width: 180, height: 180).blur(radius: 25).offset(x: 60, y: 120)
            }.clipped()
        }
        .clipShape(RoundedRectangle(cornerRadius: 30))
    }
    private var copy: some View {
        VStack(alignment: .leading, spacing: 18) {
            Label(isManaging ? "YOUR CORNER OF BEAT" : "CONNECTION, WITHOUT THE BOXES", systemImage: "waveform")
                .font(.caption2.weight(.bold)).tracking(1.5).foregroundStyle(Color(hex: 0xD5F480))
            Text(isManaging ? "Small invitation.\nBig possibility." : "Your people.\nYour pace.")
                .font(.system(.largeTitle, design: .rounded).weight(.heavy))
                .foregroundStyle(.white).fixedSize(horizontal: false, vertical: true)
            Text(isManaging ? "Invitations you’ve made. Conversations waiting to happen."
                 : "Share a moment, a curiosity, a little quiet. Start with what feels like you.")
                .font(.body).foregroundStyle(Color(hex: 0xD5D0E6)).lineSpacing(3)
        }
    }
    private var action: some View {
        Button(action: onCompose) {
            HStack {
                Text("Make an invitation")
                Spacer()
                Image(systemName: "arrow.up.right")
            }
            .font(.headline).padding(.horizontal, 18).frame(minHeight: 56)
            .foregroundStyle(BeatTheme.brandDark)
            .background(Color(hex: 0xD5F480)).clipShape(RoundedRectangle(cornerRadius: 18))
        }.buttonStyle(.plain).accessibilityIdentifier("invitation.compose")
    }
}
