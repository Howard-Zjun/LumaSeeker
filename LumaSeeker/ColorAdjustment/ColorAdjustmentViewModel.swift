//
//  ColorAdjustmentViewModel.swift
//  LightChaser
//
//  Created by Howard-Zjun on 2026/8/12.
//

import RxSwift
import UIKit

final class ColorAdjustmentViewModel: NSObject {

    private let colorEditHistoryStore: ColorEditHistoryStore = .default

    var colorEditHistoryObservable: Observable<[ColorValue]> {
        colorEditHistoryStore.historyObservable.map { $0.map { $0 as ColorValue } }
    }
    var colorEditHistoryCount: Int { colorEditHistoryStore.history.count }

    func save(_ color: ColorValue) {
        colorEditHistoryStore.appendToFirst([color.rgbColorValue])
    }

    func colorEditHistory(at index: Int) -> ColorValue? {
        let history = colorEditHistoryStore.history
        guard history.indices.contains(index) else { return nil }
        return history[index]
    }

    func deleteColorEditHistory(at index: Int) {
        colorEditHistoryStore.remove(at: index)
    }
}
