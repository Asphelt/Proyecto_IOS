//
//  MovieStore.swift
//  SwiftUIMovieDb
//
//  Created by Alfian Losari on 23/05/20.
//  Copyright © 2020 Alfian Losari. All rights reserved.
//

import Foundation

class MovieStore: MovieService {
    
    static let shared = MovieStore()
    private init() {}
    
    private let apiKey = "11f4c276cc0e3331c3b6f9709303b339"
    private let baseAPIURL = "https://api.themoviedb.org/3"
    private let urlSession = URLSession.shared
    private let jsonDecoder = Utils.jsonDecoder
    
    func fetchMovies(from endpoint: MovieListEndpoint) async throws -> [Movie] {
        guard let url = URL(string: "\(baseAPIURL)/movie/\(endpoint.rawValue)") else {
            throw MovieError.invalidEndpoint
        }
        let movieResponse: MovieResponse = try await self.loadURLAndDecode(url: url)
        return movieResponse.results
    }
    
    func fetchMovie(id: Int) async throws -> Movie {
        guard let url = URL(string: "\(baseAPIURL)/movie/\(id)") else {
            throw MovieError.invalidEndpoint
        }
        return try await self.loadURLAndDecode(url: url, params: [
            "append_to_response": "videos,credits"
        ])
    }
    
    func searchMovie(query: String) async throws -> [Movie] {
        guard let url = URL(string: "\(baseAPIURL)/search/movie") else {
            throw MovieError.invalidEndpoint
        }
        let movieResponse: MovieResponse = try await self.loadURLAndDecode(url: url, params: [
            "language": "en-US",
            "include_adult": "false",
            "region": "US",
            "query": query
        ])
        
        return movieResponse.results
    }
    
    private func loadURLAndDecode<D: Decodable>(url: URL, params: [String: String]? = nil) async throws -> D {
        guard var urlComponents = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            throw MovieError.invalidEndpoint
        }
        
        var queryItems = [URLQueryItem(name: "api_key", value: apiKey)]
        if let params = params {
            queryItems.append(contentsOf: params.map { URLQueryItem(name: $0.key, value: $0.value) })
        }
        
        urlComponents.queryItems = queryItems
        
        guard let finalURL = urlComponents.url else {
            throw MovieError.invalidEndpoint
        }
        
        print("🌐 Requesting URL: \(finalURL.absoluteString.replacingOccurrences(of: apiKey, with: "***"))")
        
        do {
            let (data, response) = try await urlSession.data(from: finalURL)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                print("❌ Invalid response type")
                throw MovieError.invalidResponse
            }
            
            print("📡 Response status code: \(httpResponse.statusCode)")
            
            guard 200..<300 ~= httpResponse.statusCode else {
                if let errorString = String(data: data, encoding: .utf8) {
                    print("❌ Error response: \(errorString)")
                }
                if httpResponse.statusCode == 401 {
                    print("🔑 ERROR: Invalid API Key. Please replace 'NEWSAPI' with your actual TMDB API key in MovieStore.swift")
                }
                throw MovieError.invalidResponse
            }
            
            do {
                return try self.jsonDecoder.decode(D.self, from: data)
            } catch let decodingError as DecodingError {
                print("❌ Decoding error: \(decodingError)")
                if let dataString = String(data: data, encoding: .utf8) {
                    print("Response data: \(dataString.prefix(500))")
                }
                throw MovieError.serializationError
            }
        } catch {
            if error is MovieError {
                throw error
            }
            print("❌ Network error: \(error.localizedDescription)")
            throw error
        }
    }

}
