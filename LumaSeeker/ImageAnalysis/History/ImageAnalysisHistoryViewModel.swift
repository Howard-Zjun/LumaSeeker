//
//  ImageAnalysisHistoryViewModel.swift
//  LumaSeeker
//
//  Created by Howard-Zjun on 2026/8/30.
//

import RxSwift

final class ImageAnalysisHistoryViewModel {

    private let historyStore: ImageAnalysisHistoryStore = .default
    var recordsObservable: Observable<[ImageAnalysisHistoryRecord]> { historyStore.historyObservable }
    var numberOfRecords: Int { historyStore.history.count }
    var hasRecords: Bool { !historyStore.history.isEmpty }

    func record(at index: Int) -> ImageAnalysisHistoryRecord? {
        guard historyStore.history.indices.contains(index) else { return nil }
        return historyStore.history[index]
    }

    func remove(records: [ImageAnalysisHistoryRecord]) {
        historyStore.remove(ids: Set(records.map(\.id)))
    }

}
