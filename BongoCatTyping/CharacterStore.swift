//
//  CharacterStore.swift
//  BongoCatTyping
//

import AppKit
import ImageIO
import UniformTypeIdentifiers

/// A character made by the user. (`Character` is already a Swift type.)
///
/// Its images form a loop. Each key press moves forward `imagesPerKeyPress`
/// images and then rests, so 4 images with 2 per press play 1-2-3, then 3-4-1.
struct CatCharacter: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var imageCount: Int
    var imagesPerKeyPress: Int

    /// Half the loop, so two presses mirror each other. Loops too short for
    /// that play completely on every press.
    static func defaultImagesPerKeyPress(imageCount: Int) -> Int {
        imageCount < 4 ? max(imageCount, 1) : imageCount / 2
    }
}

enum CharacterError: LocalizedError {
    case unreadableImage(String)
    case tooFewImages

    var errorDescription: String? {
        switch self {
        case .unreadableImage(let file): "“\(file)” can't be opened as an image."
        case .tooFewImages: "A character needs at least \(CharacterStore.minImages) images."
        }
    }
}

/// Saves the user's characters and remembers which one is in use.
///
/// Each character is a folder named after its ID, holding `character.json` and
/// its images as `0.png`, `1.png` and so on.
final class CharacterStore: ObservableObject {
    static let shared = CharacterStore()
    static let minImages = 2
    static let maxImages = 60
    /// Enough for the cat at 2x size on a Retina display.
    static let maxPixelSize = 800

    private static let selectionKey = "selectedCharacter"
    private static let infoFile = "character.json"
    private static let builtInImages = [
        "BothHandsUpTransparent", "LeftHandDownTransparent",
        "BothHandsUpTransparent", "RightHandDownTransparent",
    ].compactMap { NSImage(named: $0) }

    @Published private(set) var characters: [CatCharacter] = []
    /// The character in use, or nil for the built-in cat.
    @Published private(set) var selectedID: UUID?
    /// Images of the character in use.
    @Published private(set) var images = CharacterStore.builtInImages

    private let folder: URL
    private let defaults: UserDefaults

    init(folder: URL = CharacterStore.defaultFolder, defaults: UserDefaults = .standard) {
        self.folder = folder
        self.defaults = defaults
        characters = loadCharacters()
        show(defaults.string(forKey: Self.selectionKey).flatMap(UUID.init))
    }

    static var defaultFolder: URL {
        URL.applicationSupportDirectory
            .appending(path: Bundle.main.bundleIdentifier ?? "BongoCatTyping")
            .appending(path: "Characters")
    }

    var selected: CatCharacter? {
        characters.first { $0.id == selectedID }
    }

    var imagesPerKeyPress: Int {
        selected?.imagesPerKeyPress ?? 2
    }

    func select(_ id: UUID?) {
        show(id)
        defaults.set(selectedID?.uuidString, forKey: Self.selectionKey)
    }

    /// Adds a character, or replaces the one with the same ID, and selects it.
    func save(id: UUID = UUID(), name: String, images: [Data], imagesPerKeyPress: Int) throws {
        guard images.count >= Self.minImages else { throw CharacterError.tooFewImages }
        let character = CatCharacter(id: id, name: name, imageCount: images.count,
                                     imagesPerKeyPress: min(max(imagesPerKeyPress, 1), images.count))

        // Write to a new folder first, so a failure can't damage a saved character
        let files = FileManager.default
        let staging = folder.appending(path: ".new-\(UUID().uuidString)")
        defer { try? files.removeItem(at: staging) }
        try files.createDirectory(at: staging, withIntermediateDirectories: true)
        for (index, data) in images.enumerated() {
            try data.write(to: staging.appending(path: "\(index).png"))
        }
        try JSONEncoder().encode(character).write(to: staging.appending(path: Self.infoFile))

        let directory = directory(for: id)
        if files.fileExists(atPath: directory.path) {
            _ = try files.replaceItemAt(directory, withItemAt: staging)
        } else {
            try files.moveItem(at: staging, to: directory)
        }
        characters = loadCharacters()
        select(id)
    }

    /// Moves a character to the Trash, so a mistake can be undone.
    func delete(_ character: CatCharacter) throws {
        try FileManager.default.trashItem(at: directory(for: character.id), resultingItemURL: nil)
        characters = loadCharacters()
        if selectedID == character.id { select(nil) }
    }

    func imageData(for character: CatCharacter) -> [Data] {
        (0..<character.imageCount).compactMap {
            try? Data(contentsOf: directory(for: character.id).appending(path: "\($0).png"))
        }
    }

    /// Reads an image file as PNG data, shrinking large images. An animated
    /// file such as a GIF gives one image per frame. If it has more than
    /// `limit` frames, they are picked evenly from the whole animation.
    static func pngImages(from url: URL, limit: Int = maxImages) throws -> [Data] {
        let unreadable = CharacterError.unreadableImage(url.lastPathComponent)
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { throw unreadable }
        let total = CGImageSourceGetCount(source)
        guard total > 0 else { throw unreadable }
        let count = min(total, limit)
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
        ] as CFDictionary

        return try (0..<count).map { index in
            let output = NSMutableData()
            guard let image = CGImageSourceCreateThumbnailAtIndex(source, index * total / count, options),
                  let destination = CGImageDestinationCreateWithData(
                    output, UTType.png.identifier as CFString, 1, nil)
            else { throw unreadable }
            CGImageDestinationAddImage(destination, image, nil)
            guard CGImageDestinationFinalize(destination) else { throw unreadable }
            return output as Data
        }
    }

    private func show(_ id: UUID?) {
        let character = characters.first { $0.id == id }
        let loaded = character.map { imageData(for: $0).compactMap(NSImage.init(data:)) } ?? []
        // Use the built-in cat if the character is gone or its files are damaged
        let isComplete = character != nil && loaded.count == character?.imageCount
        selectedID = isComplete ? id : nil
        images = isComplete ? loaded : Self.builtInImages
    }

    private func directory(for id: UUID) -> URL {
        folder.appending(path: id.uuidString)
    }

    private func loadCharacters() -> [CatCharacter] {
        let folders = (try? FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: nil)) ?? []
        return folders.compactMap { url in
            guard let data = try? Data(contentsOf: url.appending(path: Self.infoFile)),
                  let character = try? JSONDecoder().decode(CatCharacter.self, from: data),
                  character.id.uuidString == url.lastPathComponent,
                  character.imageCount >= Self.minImages
            else { return nil }
            return character
        }
        .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}
