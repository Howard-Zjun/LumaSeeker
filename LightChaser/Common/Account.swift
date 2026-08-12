//
//  Account.swift
//  LightChaser
//
//  Created by Howard-Zjun on 2026/8/12.
//

import UIKit

enum VipLevel {
    case free
    case level1
}

class Account: NSObject {
    
    var vipLevel: VipLevel { .level1 }
    
    lazy var controlFunctionResult: ControlFunctionResult = {
        .init(displayAnalysisColorMaxCount: displayAnalysisColorMaxCount, analysisColorAlgorithm: analysisColorAlgorithm)
    }()
}

extension Account {
    
    struct ControlFunctionResult {
        let displayAnalysisColorMaxCount: Int
        let analysisColorAlgorithm: ImageAnalysisViewModel.ColorExtractionMethod
    }
}

// MARK: - control function detail
extension Account {
    
    static var maxLevelDisplayAnalysisColorMaxCount: Int { 10 }
    
    var displayAnalysisColorMaxCount: Int {
        switch vipLevel {
        case .free: return 5
        case .level1: return Self.maxLevelDisplayAnalysisColorMaxCount
        }
    }
    
    var analysisColorAlgorithm: ImageAnalysisViewModel.ColorExtractionMethod {
        switch vipLevel {
        case .free: return .fixedBuckets
        case .level1: return .kMeans
        }
    }
}
