//
//  ImageAnalysisHistoryViewController.swift
//  LumaSeeker
//
//  Created by Howard-Zjun on 2026/8/30.
//

import RxSwift
import SnapKit
import UIKit
import RxCocoa
import MyBaseExtension

final class ImageAnalysisHistoryViewController: UIViewController {

    var onApplyRecord: ((ImageAnalysisHistoryRecord) -> Void)?
    var onReanalyzeRecord: ((ImageAnalysisHistoryRecord) -> Void)?

    private let viewModel = ImageAnalysisHistoryViewModel()
    private let disposeBag = DisposeBag()

    private lazy var tableView: UITableView = {
        let tableView = UITableView(frame: .zero, style: .insetGrouped)
        tableView.backgroundColor = .clear
        tableView.dataSource = self
        tableView.delegate = self
        tableView.rowHeight = 96
        tableView.allowsMultipleSelectionDuringEditing = true
        tableView.mRegister(ImageAnalysisHistoryCell.self)
        return tableView
    }()

    private lazy var emptyLabel: UILabel = {
        let label = UILabel()
        label.text = NSLocalizedString("imageAnalysis.history.empty", comment: "Image analysis history empty state")
        label.font = .preferredFont(forTextStyle: .body)
        label.textColor = .detailTextColor
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()

    private lazy var editBarButtonItem = UIBarButtonItem(
        title: NSLocalizedString("common.edit", comment: "Edit button"),
        style: .plain,
        target: self,
        action: #selector(didTapEdit)
    )

    private lazy var deleteBarButtonItem = UIBarButtonItem(
        barButtonSystemItem: .trash,
        target: self,
        action: #selector(didTapDelete)
    )

    private lazy var editModeBackBarButtonItem = UIBarButtonItem(
        image: UIImage(systemName: "chevron.left"),
        style: .plain,
        target: self,
        action: #selector(didTapEditModeBack)
    )

    override func viewDidLoad() {
        super.viewDidLoad()
        configureView()
        configureConstraints()
        bindViewModel()
    }
}

private extension ImageAnalysisHistoryViewController {

    func configureView() {
        view.backgroundColor = .mainBackground
        navigationItem.title = NSLocalizedString("imageAnalysis.history.title", comment: "Image analysis history screen title")
        navigationItem.rightBarButtonItem = editBarButtonItem
        deleteBarButtonItem.isEnabled = false
        view.addSubview(tableView)
    }

    func configureConstraints() {
        tableView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
    }

    func bindViewModel() {
        viewModel.recordsObservable
            .observe(on: MainScheduler.instance)
            .bind(with: self) { owner, _ in
                owner.tableView.backgroundView = owner.viewModel.hasRecords ? nil : owner.emptyLabel
                owner.tableView.reloadData()
                owner.updateDeleteAvailability()
            }
            .disposed(by: disposeBag)
    }
}

extension ImageAnalysisHistoryViewController {

    @objc func didTapEdit() {
        updateEditingState(isEditing: !tableView.isEditing)
    }

    @objc func didTapEditModeBack() {
        updateEditingState(isEditing: false)
    }

    func updateEditingState(isEditing: Bool) {
        tableView.setEditing(isEditing, animated: true)
        navigationItem.setRightBarButton(isEditing ? deleteBarButtonItem : editBarButtonItem, animated: true)
        navigationItem.hidesBackButton = isEditing
        navigationItem.setLeftBarButton(isEditing ? editModeBackBarButtonItem : nil, animated: true)
        updateDeleteAvailability()
    }

    func updateDeleteAvailability() {
        deleteBarButtonItem.isEnabled = !(tableView.indexPathsForSelectedRows?.isEmpty ?? true)
    }

    @objc func didTapDelete() {
        guard let selectedRows = tableView.indexPathsForSelectedRows else { return }
        let selectedRecords = selectedRows.compactMap { indexPath in
            viewModel.record(at: indexPath.row)
        }
        viewModel.remove(records: selectedRecords)
        didTapEdit()
    }
}

extension ImageAnalysisHistoryViewController: UITableViewDataSource {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        viewModel.numberOfRecords
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let record = viewModel.record(at: indexPath.row) else {
            return UITableViewCell()
        }
        let cell = tableView.mDequeueReusableCell(ImageAnalysisHistoryCell.self, indexPath: indexPath)
        cell.configure(record: record)
        return cell
    }
}

extension ImageAnalysisHistoryViewController: UITableViewDelegate {

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard !tableView.isEditing else {
            updateDeleteAvailability()
            return
        }
        guard let record = viewModel.record(at: indexPath.row) else { return }
        tableView.deselectRow(at: indexPath, animated: true)
        presentActions(for: record)
    }

    func tableView(_ tableView: UITableView, didDeselectRowAt indexPath: IndexPath) {
        updateDeleteAvailability()
    }

    func presentActions(for record: ImageAnalysisHistoryRecord) {
        let alert = UIAlertController(
            title: NSLocalizedString("imageAnalysis.history.actions.title", comment: "Image analysis history action title"),
            message: nil,
            preferredStyle: .actionSheet
        )
        alert.addAction(UIAlertAction(
            title: NSLocalizedString("imageAnalysis.history.reanalyze", comment: "Reanalyze history record action"),
            style: .default
        ) { [weak self] _ in
            self?.onReanalyzeRecord?(record)
        })
        alert.addAction(UIAlertAction(
            title: NSLocalizedString("imageAnalysis.history.apply", comment: "Apply history record action"),
            style: .default
        ) { [weak self] _ in
            self?.onApplyRecord?(record)
        })
        alert.addAction(UIAlertAction(title: NSLocalizedString("common.cancel", comment: "Cancel button"), style: .cancel))
        if let popoverPresentationController = alert.popoverPresentationController {
            popoverPresentationController.sourceView = tableView
            popoverPresentationController.sourceRect = tableView.bounds
        }
        present(alert, animated: true)
    }
}
