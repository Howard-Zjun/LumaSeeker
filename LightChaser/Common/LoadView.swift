//
//  LoadView.swift
//  ClearSight
//
//  Created by Howard-Zjun on 2026/8/7.
//

import SnapKit
import UIKit

final class LoadView: UIView {

    private enum Layout {
        static let contentInset: CGFloat = 20
    }

    private lazy var activityIndicatorView: UIActivityIndicatorView = {
        let indicatorView = UIActivityIndicatorView(style: .large)
        indicatorView.color = .detailTextColor
        indicatorView.startAnimating()
        return indicatorView
    }()

    private lazy var contentView: UIView = {
        let view = UIView()
        view.backgroundColor = .clear
        view.layer.cornerRadius = 12
        return view
    }()

    override init(frame: CGRect = .zero) {
        super.init(frame: frame)
        backgroundColor = .loadBackground
        accessibilityViewIsModal = true
        setupView()
        setupConstraints()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func show() {
        executeOnMain { [weak self] in
            guard let self, superview == nil, let window = keyWindow else { return }

            alpha = 0
            window.addSubview(self)
            snp.makeConstraints { make in
                make.edges.equalToSuperview()
            }
            UIView.animate(withDuration: 0.2) {
                self.alpha = 1
            }
        }
    }

    func dismiss(completion: (() -> Void)? = nil) {
        executeOnMain { [weak self] in
            guard let self, superview != nil else {
                completion?()
                return
            }

            UIView.animate(withDuration: 0.2, animations: {
                self.alpha = 0
            }, completion: { _ in
                self.removeFromSuperview()
                completion?()
            })
        }
    }

    private func setupView() {
        addSubview(contentView)
        contentView.addSubview(activityIndicatorView)
    }

    private func setupConstraints() {
        contentView.snp.makeConstraints { make in
            make.center.equalToSuperview()
        }
        activityIndicatorView.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(Layout.contentInset)
        }
    }

    private var keyWindow: UIWindow? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .filter { $0.activationState == .foregroundActive }
            .flatMap(\.windows)
            .first(where: \.isKeyWindow)
    }

    private func executeOnMain(_ action: @escaping () -> Void) {
        if Thread.isMainThread {
            action()
        } else {
            DispatchQueue.main.async(execute: action)
        }
    }
}
