//
//  App.swift
//  LightChaser
//
//  Created by Howard-Zjun on 2026/8/12.
//

import UIKit

enum Environment {
    case dev
    case uat
    case production
    
    var isDev: Bool { self == .dev }
    var isUAT: Bool { self == .uat }
}

#if LUMASEEKER_DEV
let environment: Environment = .dev
#elseif LUMASEEKER_UAT
let environment: Environment = .uat
#else
let environment: Environment = .production
#endif

struct App {

    static let loadView = LoadView()

    static let account = Account()
    
    static let resourceDomain: String = "https://howard-zjun.github.io/LumaSeeker-Support"

    private static let agreementLanguageCode: String = {
        Locale.preferredLanguages.first?.lowercased().hasPrefix("zh") == true ? "cn" : "en"
    }()

    static let privacyPolicyLink: String = "\(resourceDomain)/privacy_policy_\(agreementLanguageCode).html"
    
    static let termsOfUseLink: String = "\(resourceDomain)/user_agreement_\(agreementLanguageCode).html"
    
    static let feedbackEmail = "howard-zjun@zohomail.com"
}
