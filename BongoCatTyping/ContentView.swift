//
//  ContentView.swift
//  BongoCatTyping
//
//  Created by 楊皓程 on 2025/4/9.
//

import SwiftUI
import AppKit
import Cocoa

struct ContentView: View {
    @StateObject private var monitor = KeyBoardMonitor()
    @AppStorage(CatScale.key) private var scale = CatScale.defaultValue
    @ObservedObject private var characters = CharacterStore.shared
    @StateObject private var player = ImagePlayer()
    @State private var draggingOffset: CGSize = .zero
    @State private var position: CGSize = .zero
    
    var body: some View {
        let size = CatScale.size(for: scale)
        ZStack{
            // Transparent background
            Color.clear
            // Pet image
            if !characters.images.isEmpty {
                Image(nsImage: characters.images[player.index % characters.images.count])
                    .resizable().scaledToFit().frame(width: size, height: size)
            }
        }
        .frame(width: size, height: size)
        .offset(x: position.width + draggingOffset.width,
                y: position.height + draggingOffset.height)
        .gesture(WindowDragGesture())
        .onChange(of: monitor.pressCount) {
            player.press(imageCount: characters.images.count,
                         imagesPerKeyPress: characters.imagesPerKeyPress)
        }
        .onChange(of: characters.images) { player.reset() }
    }
}

/*
HELLO world. this is a cat who type with you ! SO CUTE!!!!!!!!
 */
