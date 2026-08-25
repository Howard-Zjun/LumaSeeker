//
//  ColorEditHistoryStore.swift
//  LightChaser
//
//  Created by Howard-Zjun on 2026/8/13.
//

import RxCocoa
import RxSwift
import UIKit

final class ColorEditHistoryStore: NSObject {

    private let fileManager: FileManager
    private let historyFileName = "color_edit_history.json"

    private let historyRelay: BehaviorRelay<[ColorValue]>
    var historyObservable: Observable<[ColorValue]> { historyRelay.asObservable() }
    var history: [ColorValue] { historyRelay.value }

    static var `default`: ColorEditHistoryStore = .init()

    private override init() {
        fileManager = .default
        historyRelay = BehaviorRelay(value: [])
        super.init()
        historyRelay.accept(loadHistory())
    }

    func appendToFirst(_ colors: [ColorValue]) {
        guard !colors.isEmpty else { return }
        let history = colors + historyRelay.value
        historyRelay.accept(history)
        save(history)
    }
    
    func appendToLast(_ colors: [ColorValue]) {
        guard !colors.isEmpty else { return }
        let history =  historyRelay.value + colors
        historyRelay.accept(history)
        save(history)
    }

    func remove(at index: Int) {
        var history = historyRelay.value
        guard history.indices.contains(index) else { return }
        history.remove(at: index)
        historyRelay.accept(history)
        save(history)
    }

    private func loadHistory() -> [ColorValue] {
        if let data = try? Data(contentsOf: historyFileURL),
           let colors = try? JSONDecoder().decode([ColorValue].self, from: data) {
            return colors
        }

        return []
    }

    private func save(_ colors: [ColorValue]) {
        guard let data = try? JSONEncoder().encode(colors) else { return }
        try? data.write(to: historyFileURL, options: .atomic)
    }

    private var historyFileURL: URL {
        let applicationSupportURL = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let lightChaserURL = applicationSupportURL.appendingPathComponent("LightChaser", isDirectory: true)
        try? fileManager.createDirectory(at: lightChaserURL, withIntermediateDirectories: true)
        return lightChaserURL.appendingPathComponent(historyFileName)
    }

}
