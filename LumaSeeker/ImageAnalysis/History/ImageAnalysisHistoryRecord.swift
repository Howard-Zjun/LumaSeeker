//
//  ImageAnalysisHistoryRecord.swift
//  LumaSeeker
//
//  Created by Howard-Zjun on 2026/8/30.
//

import Foundation
import UIKit

struct ImageAnalysisHistoryRecord: Codable, Equatable, Identifiable {

    let id: UUID
    let createdAt: Date
    let imageData: Data
    let mainColors: [RGBColorValue]

    init(id: UUID = UUID(), createdAt: Date = Date(), image: UIImage, mainColors: [RGBColorValue]) {
        self.id = id
        self.createdAt = createdAt
        self.imageData = image.normalizedImage()?.jpegData(compressionQuality: 0.85) ?? image.jpegData(compressionQuality: 0.85) ?? Data()
        self.mainColors = mainColors
    }

    var image: UIImage? {
        UIImage(data: imageData)
    }

}
