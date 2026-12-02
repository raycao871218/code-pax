import SwiftUI

/// App branding is independent of the assistant's character and custom avatar.
struct BrandMark: View {
    var body: some View {
        GeometryReader { geometry in
            Image("CodePaxLogo").resizable().interpolation(.high).scaledToFit()
                .clipShape(RoundedRectangle(cornerRadius: min(geometry.size.width, geometry.size.height) * 0.22))
        }.accessibilityHidden(true)
    }
}

/// Display Codex's character portrait or the user's custom avatar.
struct CodexPortrait: View {
    var body: some View { AssistantPortrait(agent: "codex") }
}

enum AssistantCharacter: String {
    case codex, claude
    var assetPrefix: String { self == .codex ? "CodePax" : "Claude" }
    var portraitAsset: String { self == .codex ? "CodePaxPortrait" : "ClaudePortrait" }
    var thinkingPrefix: String { self == .codex ? "CodePaxThinking" : "ClaudeThinking" }
}

struct AssistantPortrait: View {
    var agent: String = "codex"
    var usesTransparentPortrait = false
    var animatesIdle = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var idleFrame = 0
    @ObservedObject private var store = CustomAvatarStore.shared
    private var idleCharacter: AssistantCharacter? {
        guard animatesIdle, agent != "codex" || !store.appearance.isCustom else { return nil }
        return AssistantCharacter(rawValue: agent)
    }
    private var playing: Bool { idleCharacter != nil && !reduceMotion && scenePhase == .active }
    var body: some View {
        GeometryReader { geometry in
            Group {
                if agent == "codex", let image = store.appearance.displayPortrait {
                    Image(uiImage: image).resizable().interpolation(.high).scaledToFill()
                } else if let character = AssistantCharacter(rawValue: agent) {
                    let asset = idleCharacter != nil
                        ? IdlePortraitFrames.asset(for: character, frame: playing ? idleFrame : 0)
                        : (usesTransparentPortrait ? "\(character.assetPrefix)TransparentPortrait" : character.portraitAsset)
                    Image(asset).resizable().interpolation(.high).scaledToFit()
                } else {
                    Image(systemName: "terminal").resizable().scaledToFit().padding(10)
                }
            }.frame(width: geometry.size.width, height: geometry.size.height)
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: min(geometry.size.width, geometry.size.height) * 0.22))
        }.accessibilityHidden(true)
            .task(id: "\(agent)-\(playing)") {
                idleFrame = 0
                guard playing, let character = idleCharacter else { return }
                let durations = IdlePortraitFrames.durations(for: character)
                do {
                    while !Task.isCancelled {
                        for index in durations.indices {
                            try Task.checkCancellation()
                            idleFrame = index
                            try await Task.sleep(for: .seconds(durations[index]))
                        }
                    }
                } catch { /* SwiftUI cancels playback when hidden or paused. */ }
            }
    }
}

enum IdlePortraitFrames {
    static func durations(for character: AssistantCharacter) -> [Double] {
        character == .codex ? [6, 0.045, 0.060, 0.060, 0.085, 0.040] : [8, 0.16, 0.18, 0.47, 0.25, 0.14]
    }
    static func asset(for character: AssistantCharacter, frame: Int) -> String {
        "\(character.assetPrefix)Idle\(frame)"
    }
}
