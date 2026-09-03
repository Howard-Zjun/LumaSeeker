//
//  LocaleKeys.swift
//  LumaSeeker
//
//  Created by Howard-Zjun on 2026/9/3.
//

import Foundation

enum LocaleKeys {

    enum Common {

        static var back: String { String(localized: "common.back") }
        static var cancel: String { String(localized: "common.cancel") }
        static var confirm: String { String(localized: "common.confirm") }
        static var edit: String { String(localized: "common.edit") }
        static var `import`: String { String(localized: "common.import") }
        static var ok: String { String(localized: "common.ok") }
        static var refresh: String { String(localized: "common.refresh") }
        static var save: String { String(localized: "common.save") }
    }

    enum Tab {

        static var imageAnalysis: String { String(localized: "tab.imageAnalysis") }
        static var colorAdjustment: String { String(localized: "tab.colorAdjustment") }
        static var settings: String { String(localized: "tab.settings") }
    }

    enum Web {

        static var loadFailure: String { String(localized: "web.loadFailure") }
        static var privacyPolicy: String { String(localized: "web.privacyPolicy") }
        static var termsOfUse: String { String(localized: "web.termsOfUse") }
    }

    enum Permission {

        enum Settings {

            static var cancel: String { String(localized: "permission.settings.cancel") }
            static var open: String { String(localized: "permission.settings.open") }
        }

        enum Camera {

            enum Denied {

                static var title: String { String(localized: "permission.camera.denied.title") }
                static var message: String { String(localized: "permission.camera.denied.message") }
            }
        }
    }

    enum ImageAnalysis {

        static var description: String { String(localized: "imageAnalysis.description") }
        static var importPhoto: String { String(localized: "imageAnalysis.importPhoto") }
        static var capturePhoto: String { String(localized: "imageAnalysis.capturePhoto") }
        static var selectedColor: String { String(localized: "imageAnalysis.selectedColor") }
        static var mainColors: String { String(localized: "imageAnalysis.mainColors") }
        static var analyzing: String { String(localized: "imageAnalysis.analyzing") }
        static var analysisFailure: String { String(localized: "imageAnalysis.analysisFailure") }

        enum History {

            static var empty: String { String(localized: "imageAnalysis.history.empty") }
            static var title: String { String(localized: "imageAnalysis.history.title") }
            static var actionsTitle: String { String(localized: "imageAnalysis.history.actions.title") }
            static var reanalyze: String { String(localized: "imageAnalysis.history.reanalyze") }
            static var apply: String { String(localized: "imageAnalysis.history.apply") }
        }
    }

    enum ColorPicker {

        static var selectImage: String { String(localized: "colorPicker.selectImage") }
        static var title: String { String(localized: "colorPicker.title") }
    }

    enum ColorAdjustment {

        static var brightness: String { String(localized: "colorAdjustment.brightness") }
        static var colorEffect: String { String(localized: "colorAdjustment.colorEffect") }
        static var history: String { String(localized: "colorAdjustment.history") }

        enum Mode {

            static var box: String { String(localized: "colorAdjustment.mode.box") }
            static var wheel: String { String(localized: "colorAdjustment.mode.wheel") }
        }

        enum ValueInput {

            static var defaultTitle: String { String(localized: "colorAdjustment.valueInput.defaultTitle") }
            static var invalidFormat: String { String(localized: "colorAdjustment.valueInput.invalidFormat") }

            static func outOfRange(minimumValue: Int, maximumValue: Int) -> String {
                String(
                    format: String(localized: "colorAdjustment.valueInput.outOfRange"),
                    minimumValue,
                    maximumValue
                )
            }

            static func title(_ valueName: String) -> String {
                String(
                    format: String(localized: "colorAdjustment.valueInput.title"),
                    valueName
                )
            }
        }
    }

    enum Settings {

        static var feedback: String { String(localized: "settings.feedback") }
        static var privacyPolicy: String { String(localized: "settings.privacyPolicy") }
        static var termsOfUse: String { String(localized: "settings.termsOfUse") }
        static var title: String { String(localized: "settings.title") }
        static var version: String { String(localized: "settings.version") }
    }
}
