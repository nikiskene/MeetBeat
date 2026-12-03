import SwiftUI

struct LandingHero: View {
    let onJoin: () -> Void
    let onSignIn: () -> Void
    @Environment(\.beatCanvasSize) private var canvas
    @ScaledMetric(relativeTo: .largeTitle) private var headlineSize = 48
    @Environment(\.dynamicTypeSize) private var textSize
    private var compact: Bool { BeatCanvasMode.resolve(canvas, accessibilityText: textSize.isAccessibilitySize) == .compact }

    var body: some View {
        VStack(alignment: .leading, spacing: 40) {
            HStack {
                BeatBrand()
                Spacer()
                Button("Sign in", action: onSignIn).font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 18).frame(minHeight: 44)
                    .overlay(Capsule().stroke(BeatTheme.border))
            }
            if compact {
                copy
                orbit.frame(height: 110).accessibilityHidden(true)
            } else {
                HStack(spacing: 40) {
                    copy.frame(maxWidth: .infinity, alignment: .leading)
                    orbit.frame(maxWidth: .infinity, minHeight: 280).accessibilityHidden(true)
                }
            }
        }
        .padding(.horizontal, compact ? 26 : 40).padding(.top, 24).padding(.bottom, 44)
        .frame(maxWidth: 1200).frame(maxWidth: .infinity)
        .background(LinearGradient(colors: [BeatTheme.paper, BeatTheme.moodPanel], startPoint: .topLeading, endPoint: .bottomTrailing))
    }
    private var copy: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("FOR DIFFERENT KINDS OF MINDS").font(.caption.weight(.bold)).tracking(1.7).foregroundStyle(BeatTheme.accent)
            Text("Your people.\nYour pace.\nYour BEAT.")
                .font(.system(size: headlineSize, weight: .bold, design: .rounded))
                .foregroundStyle(BeatTheme.ink).fixedSize(horizontal: false, vertical: true)
            Text("You don’t have to fit a box to find your people. Start with something you’d enjoy sharing today.")
                .font(.body).foregroundStyle(BeatTheme.muted).lineSpacing(5)
            Button(action: onJoin) { Label("Find your people", systemImage: "arrow.up.right") }
                .buttonStyle(BeatPrimaryButtonStyle())
        }
    }
    private var orbit: some View {
        ZStack {
            Circle().stroke(BeatTheme.accent.opacity(0.16), lineWidth: 1).frame(width: 180, height: 180)
            Circle().stroke(BeatTheme.accent.opacity(0.12), lineWidth: 1).frame(width: 250, height: 250)
            Image(systemName: "waveform").font(.system(size: 48, weight: .medium)).foregroundStyle(BeatTheme.accent)
            Text("Quiet time").font(.subheadline.weight(.semibold))
                .padding(12).background(BeatTheme.card).clipShape(Capsule()).offset(x: -64, y: -50)
            Text("Deep talk").font(.subheadline.weight(.semibold))
                .padding(12).background(BeatTheme.card).clipShape(Capsule()).offset(x: 58, y: 48)
            Circle().fill(BeatTheme.gold).frame(width: 16, height: 16).offset(x: 88, y: -56)
            Circle().fill(BeatTheme.accent).frame(width: 12, height: 12).offset(x: -90, y: 62)
        }.foregroundStyle(BeatTheme.ink).clipped()
    }
}
