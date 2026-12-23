//
//  CharacterStoreTests.swift
//  BongoCatTypingTests
//

import AppKit
import Testing
@testable import BongoCatTyping

@MainActor
struct CharacterStoreTests {
    private let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    private let defaults = UserDefaults(suiteName: "CharacterStoreTests-\(UUID().uuidString)")!

    private func makeStore() -> CharacterStore {
        CharacterStore(folder: folder, defaults: defaults)
    }

    private func png(width: Int = 4, height: Int = 4) throws -> Data {
        let bitmap = try #require(NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8,
            samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        return try #require(bitmap.representation(using: .png, properties: [:]))
    }

    @Test func savedCharacterIsSelectedAndSurvivesRelaunch() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let images = try [png(width: 1), png(width: 2), png(width: 3)]
        try makeStore().save(name: "Dog", images: images, imagesPerKeyPress: 2)

        let relaunched = makeStore()
        let character = try #require(relaunched.selected)
        #expect(character.name == "Dog")
        #expect(relaunched.imagesPerKeyPress == 2)
        #expect(relaunched.images.count == 3)
        #expect(relaunched.imageData(for: character) == images)
    }

    @Test func switchingBackToBuiltInCatIsRemembered() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = makeStore()
        try store.save(name: "Dog", images: [png(), png()], imagesPerKeyPress: 1)
        store.select(nil)

        #expect(makeStore().selectedID == nil)
        #expect(makeStore().characters.count == 1)
    }

    @Test func editingReplacesInsteadOfAdding() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = makeStore()
        let id = UUID()
        try store.save(id: id, name: "Dog", images: [png(), png(), png()], imagesPerKeyPress: 3)
        let edited = try [png(width: 8), png(width: 9)]
        try store.save(id: id, name: "Puppy", images: edited, imagesPerKeyPress: 3)

        let character = try #require(store.characters.first)
        #expect(store.characters.count == 1)
        #expect(character.name == "Puppy")
        #expect(character.imagesPerKeyPress == 2)
        #expect(store.imageData(for: character) == edited)
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path) == [id.uuidString])
    }

    @Test func singleImageIsRejected() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = makeStore()
        #expect(throws: CharacterError.self) {
            try store.save(name: "Dog", images: [png()], imagesPerKeyPress: 1)
        }
        #expect(store.characters.isEmpty)
    }

    @Test func deletingSelectedCharacterFallsBackToBuiltInCat() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = makeStore()
        try store.save(name: "BongoCat test (safe to delete)", images: [png(), png()], imagesPerKeyPress: 1)
        try store.delete(#require(store.selected))

        #expect(store.characters.isEmpty)
        #expect(store.selectedID == nil)
    }

    @Test func importShrinksLargeImagesAndRejectsOtherFiles() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let large = folder.appending(path: "large.png")
        try png(width: 1600, height: 800).write(to: large)
        let data = try #require(CharacterStore.pngImages(from: large).first)
        let shrunk = try #require(NSBitmapImageRep(data: data))
        #expect(shrunk.pixelsWide == 800)
        #expect(shrunk.pixelsHigh == 400)
        #expect(shrunk.hasAlpha)

        let text = folder.appending(path: "notes.png")
        try Data("not an image".utf8).write(to: text)
        #expect(throws: CharacterError.self) { try CharacterStore.pngImages(from: text) }
    }

    @Test(arguments: [(2, 2), (3, 3), (4, 2), (8, 4)])
    func defaultImagesPerKeyPress(imageCount: Int, expected: Int) {
        #expect(CatCharacter.defaultImagesPerKeyPress(imageCount: imageCount) == expected)
    }

    @Test func eachPressMovesOneStepThroughTheLoop() async throws {
        let player = ImagePlayer()
        player.press(imageCount: 4, imagesPerKeyPress: 2)
        #expect(player.index == 1)
        player.press(imageCount: 4, imagesPerKeyPress: 2) // ignored: still playing
        #expect(player.index == 1)
        try await Task.sleep(for: .seconds(0.4))
        #expect(player.index == 2)
        player.press(imageCount: 4, imagesPerKeyPress: 2)
        #expect(player.index == 3)
        try await Task.sleep(for: .seconds(0.4))
        #expect(player.index == 0)
    }
}
