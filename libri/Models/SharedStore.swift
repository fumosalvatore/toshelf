//
//  Sharedstore.swift
//  libri
//
//  Created by Salvatore Fumo on 16/12/2026.
//

import SwiftData

enum sharedstore {
    static let appGroup = "group.com.salvatorefumo.libri"
    @MainActor
    static let container: ModelContainer = {
        let configuration = ModelConfiguration(groupContainer: .identifier (appGroup))
        do { return try ModelContainer (for: Shelf.self, SavedBook.self, configurations:configuration)}
        catch { fatalError("Could not open the library: \(error)")}
    }()
}
