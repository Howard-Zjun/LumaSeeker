//
//  ColorValueInputViewModel.swift
//  LumaSeeker
//
//  Created by Howard-Zjun on 2026/8/30.
//

import Foundation
import RxRelay
import RxSwift

struct ColorValueInputValidationResult {
    let value: Int?
    let message: String?

    var isValid: Bool { value != nil }
}

final class ColorValueInputViewModel {

    private let minimumValue: Int
    private let maximumValue: Int


    var inputText: String { inputTextRelay.value }
    private let inputTextRelay: BehaviorRelay<String>
    var validationResultObservable: Observable<ColorValueInputValidationResult> {
        inputTextRelay
            .map { [weak self] text in
                guard let self else { return ColorValueInputValidationResult(value: nil, message: nil) }
                return validationResult(for: text)
            }
    }
    
    private let confirmedValueRelay = PublishRelay<Int>()
    var confirmedValueObservable: Observable<Int> { confirmedValueRelay.asObservable() }

    init(initialValue: Int, minimumValue: Int, maximumValue: Int) {
        self.minimumValue = minimumValue
        self.maximumValue = maximumValue
        inputTextRelay = BehaviorRelay(value: String(initialValue))
    }

    func updateInputText(_ text: String) {
        inputTextRelay.accept(text)
    }

    func confirmInput() {
        guard let value = validationResult(for: inputText).value else { return }
        confirmedValueRelay.accept(value)
    }

    private func validationResult(for text: String) -> ColorValueInputValidationResult {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedText.range(of: "^-?[0-9]+$", options: .regularExpression) != nil,
              let value = Int(trimmedText) else {
            return .init(
                value: nil,
                message: NSLocalizedString(
                    "colorAdjustment.valueInput.invalidFormat",
                    comment: "Invalid manual value format"
                )
            )
        }
        guard (minimumValue ... maximumValue).contains(value) else {
            return .init(
                value: nil,
                message: String(
                    format: NSLocalizedString(
                        "colorAdjustment.valueInput.outOfRange",
                        comment: "Manual value out of range"
                    ),
                    minimumValue,
                    maximumValue
                )
            )
        }
        return .init(value: value, message: nil)
    }

}
