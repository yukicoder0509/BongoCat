//
//  CharacterEditor.swift
//  BongoCatTyping
//

import SwiftUI

/// Sheet for adding a character, or editing an existing one.
struct CharacterEditor: View {
    private struct Item: Identifiable {
        let id = UUID()
        let data: Data
        let image: NSImage

        init?(_ data: Data) {
            guard let image = NSImage(data: data) else { return nil }
            self.data = data
            self.image = image
        }
    }

    @Environment(\.dismiss) private var dismiss
    private let store: CharacterStore
    private let character: CatCharacter?

    @StateObject private var player = ImagePlayer()
    @State private var name: String
    @State private var items: [Item]
    /// Set once the user picks a value; until then it follows the image count.
    @State private var customImagesPerKeyPress: Int?
    @State private var isImporting = false
    @State private var message: String?

    init(character: CatCharacter?, store: CharacterStore = .shared) {
        self.character = character
        self.store = store
        _name = State(initialValue: character?.name ?? "")
        _items = State(initialValue: character.map(store.imageData)?.compactMap(Item.init) ?? [])
        // A saved default keeps following the image count, for example after
        // removing half of the images
        let isCustom = character.map {
            $0.imagesPerKeyPress != CatCharacter.defaultImagesPerKeyPress(imageCount: $0.imageCount)
        } ?? false
        _customImagesPerKeyPress = State(initialValue: isCustom ? character?.imagesPerKeyPress : nil)
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var imagesPerKeyPress: Int {
        let value = customImagesPerKeyPress
            ?? CatCharacter.defaultImagesPerKeyPress(imageCount: items.count)
        return min(max(value, 1), max(items.count, 1))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(character == nil ? "New Character" : "Edit Character").font(.headline)

            HStack(alignment: .top, spacing: 16) {
                preview
                VStack(alignment: .leading, spacing: 12) {
                    TextField("Name", text: $name)
                        .textFieldStyle(.roundedBorder)
                    Stepper("Images per key press: \(imagesPerKeyPress)",
                            value: Binding(get: { imagesPerKeyPress },
                                           set: { customImagesPerKeyPress = $0; player.reset() }),
                            in: 1...max(items.count, 1))
                        .disabled(items.count < CharacterStore.minImages)
                    Button("Test Key Press") {
                        player.press(imageCount: items.count, imagesPerKeyPress: imagesPerKeyPress)
                    }
                    .disabled(items.count < CharacterStore.minImages)
                }
            }

            imageStrip

            HStack {
                Button("Add Images or GIF…") { isImporting = true }
                    .disabled(items.count >= CharacterStore.maxImages)
                Button("Remove All") { items = []; imagesChanged() }
                    .disabled(items.isEmpty)
                Spacer()
                Text("\(items.count) images").foregroundStyle(.secondary)
            }

            Text(message ?? "Drag images to reorder them. Images with the same size and a transparent background look best.")
                .font(.caption)
                .foregroundStyle(message == nil ? AnyShapeStyle(.secondary) : AnyShapeStyle(.red))
                .fixedSize(horizontal: false, vertical: true)

            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Save", action: save)
                    .keyboardShortcut(.defaultAction)
                    .disabled(trimmedName.isEmpty || items.count < CharacterStore.minImages)
            }
        }
        .padding(20)
        .frame(width: 520)
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.image],
                      allowsMultipleSelection: true) { result in
            switch result {
            case .success(let urls): add(urls)
            case .failure(let error): message = error.localizedDescription
            }
        }
    }

    private var preview: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8).fill(.quaternary)
            if !items.isEmpty {
                Image(nsImage: items[player.index % items.count].image)
                    .resizable().scaledToFit().padding(6)
            }
        }
        .frame(width: 140, height: 140)
    }

    private var imageStrip: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    thumbnail(item, number: index + 1)
                }
            }
            .padding(8)
        }
        .frame(maxWidth: .infinity, minHeight: 112, maxHeight: 112)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 8))
        .overlay {
            if items.isEmpty {
                Text("Drop images or a GIF here").foregroundStyle(.secondary)
            }
        }
        .dropDestination(for: URL.self) { urls, _ in
            add(urls)
            return true
        }
    }

    private func thumbnail(_ item: Item, number: Int) -> some View {
        VStack(spacing: 4) {
            Image(nsImage: item.image)
                .resizable().scaledToFit()
                .frame(width: 72, height: 72)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 6))
                .overlay(alignment: .topTrailing) {
                    Button { remove(item) } label: {
                        Image(systemName: "xmark.circle.fill")
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, .black.opacity(0.7))
                    }
                    .buttonStyle(.plain)
                    .padding(3)
                    .accessibilityLabel("Remove image \(number)")
                }
            Text("\(number)").font(.caption).foregroundStyle(.secondary)
        }
        .draggable(item.id.uuidString)
        .dropDestination(for: String.self) { ids, _ in
            guard let from = items.firstIndex(where: { $0.id.uuidString == ids.first }),
                  let to = items.firstIndex(where: { $0.id == item.id })
            else { return false }
            move(from: from, to: to)
            return true
        }
        .contextMenu {
            Button("Duplicate") {
                if let copy = Item(item.data) { items.insert(copy, at: number); imagesChanged() }
            }
            .disabled(items.count >= CharacterStore.maxImages)
            Button("Move Left") { move(from: number - 1, to: number - 2) }
                .disabled(number == 1)
            Button("Move Right") { move(from: number - 1, to: number) }
                .disabled(number == items.count)
            Divider()
            Button("Remove") { remove(item) }
        }
    }

    private func add(_ urls: [URL]) {
        message = nil
        // Numbered files (1.png, 2.png, 10.png) go in their natural order
        for url in urls.sorted(by: { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }) {
            let room = CharacterStore.maxImages - items.count
            guard room > 0 else {
                message = "A character can have up to \(CharacterStore.maxImages) images."
                break
            }
            do {
                items += try CharacterStore.pngImages(from: url, limit: room).compactMap(Item.init)
            } catch {
                message = error.localizedDescription
            }
        }
        imagesChanged()
    }

    private func remove(_ item: Item) {
        items.removeAll { $0.id == item.id }
        imagesChanged()
    }

    private func move(from: Int, to: Int) {
        items.insert(items.remove(at: from), at: to)
        imagesChanged()
    }

    private func imagesChanged() {
        player.reset()
    }

    private func save() {
        do {
            try store.save(id: character?.id ?? UUID(), name: trimmedName,
                           images: items.map(\.data), imagesPerKeyPress: imagesPerKeyPress)
            dismiss()
        } catch {
            message = error.localizedDescription
        }
    }
}

#Preview {
    CharacterEditor(character: nil)
}
