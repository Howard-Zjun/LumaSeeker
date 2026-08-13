//
//  ColorAdjustmentViewModel.swift
//  LightChaser
//
//  Created by Howard-Zjun on 2026/8/12.
//

import RxSwift
import UIKit

final class ColorAdjustmentViewModel: NSObject {

    private let colorEditHistoryStore: ColorEditHistoryStore

    var colorEditHistoryObservable: Observable<[ColorValue]> { colorEditHistoryStore.historyObservable }
    var colorEditHistoryCount: Int { colorEditHistoryStore.history.count }

    init(colorEditHistoryStore: ColorEditHistoryStore = .default) {
        self.colorEditHistoryStore = colorEditHistoryStore
        super.init()
    }

    func save(_ color: ColorValue) {
        colorEditHistoryStore.append([color])
    }

    func colorEditHistory(at index: Int) -> ColorValue? {
        let history = colorEditHistoryStore.history
        guard history.indices.contains(index) else { return nil }
        return history[index]
    }
}
