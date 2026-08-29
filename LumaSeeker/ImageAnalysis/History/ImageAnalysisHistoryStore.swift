//
//  ImageAnalysisHistoryStore.swift
//  LumaSeeker
//
//  Created by Howard-Zjun on 2026/8/30.
//

import Foundation
import RxCocoa
import RxSwift
import UIKit

final class ImageAnalysisHistoryStore {

    static let `default` = ImageAnalysisHistoryStore()

    private let fileManager: FileManager = .default
    private let historyFileName = "image_analysis_history.json"

    private let historyRelay: BehaviorRelay<[ImageAnalysisHistoryRecord]> = .init(value: [])
    var historyObservable: Observable<[ImageAnalysisHistoryRecord]> { historyRelay.asObservable() }
    var history: [ImageAnalysisHistoryRecord] { historyRelay.value }

    private init() {
        historyRelay.accept(loadHistory())
    }

    func append(image: UIImage, mainColors: [RGBColorValue]) {
        guard !mainColors.isEmpty else { return }
        update([ImageAnalysisHistoryRecord(image: image, mainColors: mainColors)] + history)
    }

    func replaceWithNewResultAtTop(id: UUID, image: UIImage, mainColors: [RGBColorValue]) {
        guard history.contains(where: { $0.id == id }), !mainColors.isEmpty else { return }
        let newRecord = ImageAnalysisHistoryRecord(image: image, mainColors: mainColors)
        update([newRecord] + history.filter { $0.id != id })
    }

    func remove(ids: Set<UUID>) {
        guard !ids.isEmpty else { return }
        update(history.filter { !ids.contains($0.id) })
    }

    private func update(_ records: [ImageAnalysisHistoryRecord]) {
        historyRelay.accept(records)
        save(records)
    }

    private func loadHistory() -> [ImageAnalysisHistoryRecord] {
        guard let data = try? Data(contentsOf: historyFileURL),
              let records = try? JSONDecoder().decode([ImageAnalysisHistoryRecord].self, from: data) else {
            return []
        }
        return records
    }

    private func save(_ records: [ImageAnalysisHistoryRecord]) {
        guard let data = try? JSONEncoder().encode(records) else { return }
        try? data.write(to: historyFileURL, options: .atomic)
    }

    private var historyFileURL: URL {
        let applicationSupportURL = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let lumaSeekerURL = applicationSupportURL.appendingPathComponent("LumaSeeker", isDirectory: true)
        try? fileManager.createDirectory(at: lumaSeekerURL, withIntermediateDirectories: true)
        return lumaSeekerURL.appendingPathComponent(historyFileName)
    }

}
