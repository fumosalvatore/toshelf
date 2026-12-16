//
//  AppleBooksService.swift
//  libri
//
//  Created by Salvatore Fumo on 16/12/2026.
//

import Foundation
enum AppleBooksService
{static func searchURL(for text:String) -> URL?
    {var components = URLComponents(string: "https://itunes.apple.com/search")
    components?.queryItems =
    [URLQueryItem(name: "term", value: text),
    URLQueryItem(name: "media", value: "ebook"),
    URLQueryItem(name: "country", value: "it"),
    URLQueryItem(name: "limit", value: "25")]
    return components?.url
}
    static func search(text:String) async throws ->[Book]{
        guard let url = searchURL(for: text) else {return []}
        let (data, _) = try await URLSession.shared.data(from:url)
        let response = try JSONDecoder().decode(AppleBooksResponse.self, from: data)
        return response.results.map { result in
            // Autore: Apple manda un testo solo, Book vuole una lista.
            var authors: [String] = []
            if let name = result.artistName {
                authors = [name]
            }

            // Copertina: dalla miniatura 100×100 alla versione 600×600.
            var coverURL: URL? = nil
            if let small = result.artworkUrl100 {
                let big = small.absoluteString.replacingOccurrences(of: "100x100bb", with: "600x600bb")
                coverURL = URL(string: big)
            }

            return Book(
                id: "apple-\(result.trackId)",
                title: result.trackName,
                authors: authors,
                coverURL: coverURL,
                storeURL: result.trackViewUrl
            )
        }
    }
}
private struct AppleBooksResponse: Decodable {let results: [AppleBook]}
private struct AppleBook: Decodable {let trackId: Int
    let trackName: String
    let artistName: String?
    let artworkUrl100: URL?
    let trackViewUrl: URL?
}

