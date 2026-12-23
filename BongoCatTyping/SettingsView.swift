//
//  SettingsView.swift
//  BongoCatTyping
//

import SwiftUI

/// The cat's size, stored in UserDefaults as a multiple of the original size.
enum CatScale {
    static let key = "catScale"
    static let defaultValue = 1.0
    static let range = 0.5...2.0
    static let originalSize: CGFloat = 200

    /// Side length of the cat in points, limited to the allowed range.
    static func size(for scale: Double) -> CGFloat {
        originalSize * min(max(scale, range.lowerBound), range.upperBound)
    }
}

struct SettingsView: View {
    private enum Editor: Identifiable {
        case new
        case edit(CatCharacter)

        var id: String {
            switch self {
            case .new: "new"
            case .edit(let character): character.id.uuidString
            }
        }

        var character: CatCharacter? {
            if case .edit(let character) = self { character } else { nil }
        }
    }

    @ObservedObject private var store = CharacterStore.shared
    @State private var editor: Editor?
    @State private var isConfirmingDelete = false
    @State private var deleteError: String?
    @AppStorage(CatScale.key) private var scale = CatScale.defaultValue

    var body: some View {
        Form {
            LabeledContent("Size") {
                HStack {
                    Slider(value: $scale, in: CatScale.range, step: 0.1) {
                        Text("Size")
                    } minimumValueLabel: {
                        Text("0.5x")
                    } maximumValueLabel: {
                        Text("2x")
                    }
                    .labelsHidden()
                    Text("\(scale, specifier: "%.1f")x")
                        .monospacedDigit()
                        .frame(width: 40, alignment: .trailing)
                }
            }

            Picker("Character", selection: Binding(get: { store.selectedID }, set: { store.select($0) })) {
                Text("Bongo Cat").tag(UUID?.none)
                if !store.characters.isEmpty { Divider() }
                ForEach(store.characters) { character in
                    Text(character.name).tag(Optional(character.id))
                }
            }

            LabeledContent("") {
                HStack {
                    Button("Add…") { editor = .new }
                    Button("Edit…") { editor = store.selected.map(Editor.edit) }
                        .disabled(store.selected == nil)
                    Button("Delete…") { isConfirmingDelete = true }
                        .disabled(store.selected == nil)
                }
            }
        }
        .padding(20)
        .frame(width: 400)
        .sheet(item: $editor) { CharacterEditor(character: $0.character) }
        .confirmationDialog("Delete “\(store.selected?.name ?? "")”?",
                            isPresented: $isConfirmingDelete,
                            presenting: store.selected) { character in
            Button("Delete", role: .destructive) {
                do { try store.delete(character) } catch { deleteError = error.localizedDescription }
            }
        } message: { _ in
            Text("Its images will be moved to the Trash.")
        }
        .alert("Couldn't delete the character",
               isPresented: Binding(get: { deleteError != nil }, set: { if !$0 { deleteError = nil } })) {
        } message: {
            Text(deleteError ?? "")
        }
    }
}

#Preview {
    SettingsView()
}
