//
//  ImagePlayer.swift
//  BongoCatTyping
//

import Foundation

/// Moves through a character's loop of images, one key press at a time.
@MainActor
final class ImagePlayer: ObservableObject {
    @Published private(set) var index = 0
    private var animation: Task<Void, Never>?

    /// Time each image stays up. Longer animations play faster, so a key press
    /// never takes more than 0.2 seconds.
    nonisolated static func delay(imagesPerKeyPress: Int) -> Duration {
        .seconds(min(0.1, 0.2 / Double(max(imagesPerKeyPress - 1, 1))))
    }

    /// Plays one key press. Ignored while the previous one is still playing.
    func press(imageCount: Int, imagesPerKeyPress: Int) {
        guard animation == nil, imageCount > 0 else { return }
        index = (index + 1) % imageCount
        animation = Task {
            for _ in 1..<max(imagesPerKeyPress, 1) {
                try? await Task.sleep(for: Self.delay(imagesPerKeyPress: imagesPerKeyPress))
                if Task.isCancelled { return }
                index = (index + 1) % imageCount
            }
            animation = nil
        }
    }

    /// Goes back to the first image.
    func reset() {
        animation?.cancel()
        animation = nil
        index = 0
    }
}
