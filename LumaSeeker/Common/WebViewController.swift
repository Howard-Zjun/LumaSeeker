//
//  WebViewController.swift
//  ClearSight
//
//  Created by Howard-Zjun on 2026/8/10.
//

import SnapKit
import UIKit
import WebKit

enum WebDocumentType {
    case privacyPolicy
    case termsOfUse
    case custom(String)

    var title: String {
        switch self {
        case .privacyPolicy:
            NSLocalizedString("web.privacyPolicy", comment: "Privacy policy page title")
        case .termsOfUse:
            NSLocalizedString("web.termsOfUse", comment: "Terms of use page title")
        case .custom(let title):
            title
        }
    }
}

final class WebViewController: UIViewController {

    private let documentType: WebDocumentType
    private let url: URL
    private var progressObservation: NSKeyValueObservation?

    private lazy var webView: WKWebView = {
        let webView = WKWebView()
        webView.navigationDelegate = self
        return webView
    }()

    private lazy var progressView: UIProgressView = {
        let progressView = UIProgressView(progressViewStyle: .bar)
        progressView.progressTintColor = .systemBlue
        progressView.trackTintColor = .clear
        progressView.isHidden = true
        return progressView
    }()

    private lazy var errorLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.text = NSLocalizedString("web.loadFailure", comment: "Web page load failure message")
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()

    private lazy var refreshButton: UIButton = {
        var configuration = UIButton.Configuration.filled()
        configuration.title = NSLocalizedString("common.refresh", comment: "Refresh button")
        configuration.baseBackgroundColor = .systemBlue
        configuration.baseForegroundColor = .white
        configuration.cornerStyle = .capsule
        let button = UIButton(configuration: configuration)
        button.addTarget(self, action: #selector(refreshButtonTapped), for: .touchUpInside)
        return button
    }()

    private lazy var errorStackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [errorLabel, refreshButton])
        stackView.axis = .vertical
        stackView.alignment = .center
        stackView.spacing = 16
        stackView.isHidden = true
        return stackView
    }()

    init(documentType: WebDocumentType, url: URL) {
        self.documentType = documentType
        self.url = url
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupNavigationBar()
        setupView()
        setupConstraints()
        observeLoadingProgress()
        loadDocument()
    }
}

private extension WebViewController {

    func setupNavigationBar() {
        navigationItem.title = documentType.title
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "chevron.left"),
            style: .plain,
            target: self,
            action: #selector(backButtonTapped)
        )
        navigationItem.leftBarButtonItem?.accessibilityLabel = NSLocalizedString("common.back", comment: "Back button accessibility label")
    }

    func setupView() {
        view.backgroundColor = .systemBackground
        view.addSubview(webView)
        view.addSubview(progressView)
        view.addSubview(errorStackView)
    }

    func setupConstraints() {
        webView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        progressView.snp.makeConstraints { make in
            make.top.leading.trailing.equalToSuperview()
            make.height.equalTo(2)
        }
        errorStackView.snp.makeConstraints { make in
            make.center.equalToSuperview()
            make.leading.trailing.equalToSuperview().inset(32)
        }
        refreshButton.snp.makeConstraints { make in
            make.height.greaterThanOrEqualTo(44)
        }
    }

    func loadDocument() {
        errorStackView.isHidden = true
        webView.isHidden = false
        showProgressView()

        var request = URLRequest(url: url)
        request.timeoutInterval = 8
        webView.load(request)
    }

    func showLoadFailure() {
        webView.stopLoading()
        webView.isHidden = true
        errorStackView.isHidden = false
        progressView.isHidden = true
    }

    func observeLoadingProgress() {
        progressObservation = webView.observe(\.estimatedProgress, options: [.new]) { [weak self] webView, _ in
            guard let self else { return }
            self.progressView.setProgress(Float(webView.estimatedProgress), animated: true)
        }
    }

    func showProgressView() {
        progressView.layer.removeAllAnimations()
        progressView.alpha = 1
        progressView.progress = 0
        progressView.isHidden = false
    }

    func hideProgressView() {
        progressView.setProgress(1, animated: true)
        UIView.animate(withDuration: 0.2, delay: 0.2, options: .beginFromCurrentState) { [weak self] in
            self?.progressView.alpha = 0
        } completion: { [weak self] _ in
            guard let self, !self.webView.isLoading else { return }
            self.progressView.isHidden = true
        }
    }
}

private extension WebViewController {

    @objc func backButtonTapped() {
        dismiss(animated: true)
    }

    @objc func refreshButtonTapped() {
        loadDocument()
    }
}

extension WebViewController: WKNavigationDelegate {

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation?) {
        errorStackView.isHidden = true
        webView.isHidden = false
        showProgressView()
    }

    func webView(
        _ webView: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation?,
        withError error: Error
    ) {
        showLoadFailure()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation?, withError error: Error) {
        showLoadFailure()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation?) {
        hideProgressView()
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationResponse: WKNavigationResponse,
        decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void
    ) {
        guard let response = navigationResponse.response as? HTTPURLResponse,
              !(200...399).contains(response.statusCode) else {
            decisionHandler(.allow)
            return
        }
        decisionHandler(.cancel)
        showLoadFailure()
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        showLoadFailure()
    }
}
