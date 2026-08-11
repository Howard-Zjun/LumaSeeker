//
//  AsyncActivity.swift
//  ClearSight
//
//  Created by Howard-Zjun on 2026/8/7.
//

import Foundation

enum AsyncActivity {
    case inProgress
    case success
    case failure
}

protocol AsyncEvent {}

struct EventActivity<T: AsyncEvent> {
    let activity: AsyncActivity
    let event: T
    let extra: Any?

    init(activity: AsyncActivity, event: T, extra: Any? = nil) {
        self.activity = activity
        self.event = event
        self.extra = extra
    }
}
