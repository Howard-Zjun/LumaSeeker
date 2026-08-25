//
//  SettingsViewController.swift
//  LightChaser
//

import SnapKit
import UIKit
import MyBaseExtension

final class SettingsViewController: UIViewController {

    private var privacyPolicyURL: URL? { .init(string: App.privacyPolicyLink) }
    private var termsOfUseURL: URL? { .init(string: App.termsOfUseLink) }

    private enum Item: Int, CaseIterable {
        case privacyPolicy
        case termsOfUse
        case version
        case feedback

        var title: String {
            switch self {
            case .privacyPolicy:
                NSLocalizedString("settings.privacyPolicy", comment: "Privacy policy setting")
            case .termsOfUse:
                NSLocalizedString("settings.termsOfUse", comment: "Terms of use setting")
            case .version:
                NSLocalizedString("settings.version", comment: "App version setting")
            case .feedback:
                NSLocalizedString("settings.feedback", comment: "Feedback setting")
            }
        }
    }

    private let feedbackEmail = "howard-zjun@zohomail.com"

    private lazy var tableView: UITableView = {
        let tableView = UITableView(frame: .zero, style: .insetGrouped)
        tableView.backgroundColor = .clear
        tableView.dataSource = self
        tableView.delegate = self
        tableView.rowHeight = 56
        tableView.separatorInset = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
        tableView.mRegister(SettingsCell.self)
        return tableView
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        configureView()
        configureHierarchy()
        configureConstraints()
    }
}

private extension SettingsViewController {

    func configureView() {
        view.backgroundColor = .mainBackground
        navigationItem.title = NSLocalizedString("settings.title", comment: "Settings screen title")
    }

    func configureHierarchy() {
        view.addSubview(tableView)
    }

    func configureConstraints() {
        tableView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
    }

    var appVersion: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "--"
        let build = Bundle.main.object(forInfoDictionaryKey: kCFBundleVersionKey as String) as? String
        return build.map { "\(version) (\($0))" } ?? version
    }

    func showFeedbackEmail() {
        let alert = UIAlertController(
            title: NSLocalizedString("settings.feedback", comment: "Feedback alert title"),
            message: feedbackEmail,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: NSLocalizedString("common.ok", comment: "Confirmation button"), style: .default))
        present(alert, animated: true)
    }
}

extension SettingsViewController: UITableViewDataSource {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        Item.allCases.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let item = Item(rawValue: indexPath.row) else {
            return UITableViewCell()
        }
        let cell = tableView.mDequeueReusableCell(SettingsCell.self, indexPath: indexPath)

        cell.configure(
            title: item.title,
            detail: item == .version ? appVersion : nil,
            showsDisclosureIndicator: item != .version
        )
        return cell
    }
}

extension SettingsViewController: UITableViewDelegate {

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)

        guard let item = Item(rawValue: indexPath.row) else { return }
        switch item {
        case .privacyPolicy:
            presentDocument(.privacyPolicy, at: privacyPolicyURL)
        case .termsOfUse:
            presentDocument(.termsOfUse, at: termsOfUseURL)
        case .version:
            break
        case .feedback:
            showFeedbackEmail()
        }
    }

    func presentDocument(_ documentType: WebDocumentType, at url: URL?) {
        guard let url else { return }
        let viewController = WebViewController(documentType: documentType, url: url)
        let navigationController = UINavigationController(rootViewController: viewController)
        navigationController.modalPresentationStyle = .fullScreen
        present(navigationController, animated: true)
    }
}
