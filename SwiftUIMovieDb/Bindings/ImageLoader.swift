//
//  ImageLoader.swift
//  SwiftUIMovieDb
//
//  Created by Alfian Losari on 23/05/20.
//  Copyright © 2020 Alfian Losari. All rights reserved.
//

import SwiftUI
import UIKit

private let _imageCache = NSCache<AnyObject, AnyObject>()

class ImageLoader: ObservableObject {
    
    @Published var image: UIImage?
    @Published var isLoading = false
    
    var imageCache = _imageCache
    private let urlSession = URLSession.shared

    func loadImage(with url: URL) {
        let urlString = url.absoluteString
        if let imageFromCache = imageCache.object(forKey: urlString as AnyObject) as? UIImage {
            DispatchQueue.main.async { [weak self] in
                self?.image = imageFromCache
            }
            return
        }
        
        DispatchQueue.main.async { [weak self] in
            self?.isLoading = true
        }
        
        Task {
            do {
                let (data, response) = try await urlSession.data(from: url)
                
                guard let httpResponse = response as? HTTPURLResponse,
                      200..<300 ~= httpResponse.statusCode else {
                    await MainActor.run {
                        self.isLoading = false
                    }
                    return
                }
                
                guard let image = UIImage(data: data) else {
                    await MainActor.run {
                        self.isLoading = false
                    }
                    return
                }
                
                self.imageCache.setObject(image, forKey: urlString as AnyObject)
                
                await MainActor.run {
                    self.image = image
                    self.isLoading = false
                }
            } catch {
                print("Error loading image: \(error.localizedDescription)")
                await MainActor.run {
                    self.isLoading = false
                }
            }
        }
    }
}
