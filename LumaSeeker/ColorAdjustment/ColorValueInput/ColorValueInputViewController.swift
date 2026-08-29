//
//  ColorValueInputViewController.swift
//  LumaSeeker
//
//  Created by Howard-Zjun on 2026/8/30.
//

import RxSwift
import SnapKit
import UIKit

final class ColorValueInputViewController: UIViewController {

    var onConfirm: ((Int) -> Void)?

    private let titleText: String
    private let viewModel: ColorValueInputViewModel
    private let disposeBag = DisposeBag()

    private lazy var dimmingView: UIControl = {
        let view = UIControl()
        view.backgroundColor = UIColor.black.withAlphaComponent(0.35)
        view.addTarget(self, action: #selector(didTapCancel), for: .touchUpInside)
        return view
    }()

    private lazy var containerView: UIView = {
        let view = UIView()
        view.backgroundColor = .contentBackground
        view.layer.cornerRadius = 14
        return view
    }()

    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .headline)
        label.text = String(
            format: NSLocalizedString("colorAdjustment.valueInput.title", comment: "Manual value input dialog title"),
            titleText
        )
        label.textAlignment = .center
        return label
    }()

    private lazy var textField: UITextField = {
        let textField = UITextField()
        textField.borderStyle = .roundedRect
        textField.font = .preferredFont(forTextStyle: .body)
        textField.keyboardType = .numbersAndPunctuation
        textField.text = viewModel.inputText
        textField.addTarget(self, action: #selector(didChangeText), for: .editingChanged)
        return textField
    }()

    private lazy var validationLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .caption1)
        label.textColor = .warningTextColor
        label.numberOfLines = 1
        label.adjustsFontSizeToFitWidth = true
        label.isHidden = true
        return label
    }()

    private lazy var cancelButton: UIButton = makeButton(
        title: NSLocalizedString("common.cancel", comment: "Cancel button"),
        backgroundColor: .systemGray
    )
    private lazy var confirmButton: UIButton = makeButton(
        title: NSLocalizedString("common.confirm", comment: "Confirm button"),
        backgroundColor: .confirmationButtonColor
    )

    private lazy var buttonStackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [cancelButton, confirmButton])
        stackView.axis = .horizontal
        stackView.distribution = .fillEqually
        stackView.spacing = 12
        return stackView
    }()

    init(title: String, initialValue: Int, minimumValue: Int, maximumValue: Int) {
        titleText = title
        viewModel = ColorValueInputViewModel(
            initialValue: initialValue,
            minimumValue: minimumValue,
            maximumValue: maximumValue
        )
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
        modalTransitionStyle = .crossDissolve
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupView()
        setupConstraints()
        setupActions()
        bindViewModel()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        textField.becomeFirstResponder()
    }

    private func setupView() {
        view.addSubview(dimmingView)
        view.addSubview(containerView)
        containerView.addSubview(titleLabel)
        containerView.addSubview(textField)
        containerView.addSubview(validationLabel)
        containerView.addSubview(buttonStackView)
    }

    private func setupConstraints() {
        dimmingView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        containerView.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.centerY.equalToSuperview().priority(.low)
            make.leading.trailing.equalToSuperview().inset(24)
            make.top.greaterThanOrEqualTo(view.safeAreaLayoutGuide).offset(20)
            make.bottom.lessThanOrEqualTo(view.keyboardLayoutGuide.snp.top).offset(-20)
        }
        titleLabel.snp.makeConstraints { make in
            make.top.equalToSuperview().inset(24)
            make.leading.trailing.equalToSuperview().inset(20)
        }
        textField.snp.makeConstraints { make in
            make.top.equalTo(titleLabel.snp.bottom).offset(20)
            make.leading.trailing.equalToSuperview().inset(20)
            make.height.equalTo(44)
        }
        validationLabel.snp.makeConstraints { make in
            make.top.equalTo(textField.snp.bottom).offset(6)
            make.leading.trailing.equalTo(textField)
        }
        buttonStackView.snp.makeConstraints { make in
            make.top.equalTo(validationLabel.snp.bottom).offset(20)
            make.leading.trailing.bottom.equalToSuperview().inset(20)
            make.height.equalTo(44)
        }
    }

    private func setupActions() {
        cancelButton.addTarget(self, action: #selector(didTapCancel), for: .touchUpInside)
        confirmButton.addTarget(self, action: #selector(didTapConfirm), for: .touchUpInside)
    }

    private func bindViewModel() {
        viewModel.validationResultObservable
            .observe(on: MainScheduler.instance)
            .subscribe(with: self) { owner, result in
                owner.renderValidationResult(result)
            }
            .disposed(by: disposeBag)

        viewModel.confirmedValueObservable
            .observe(on: MainScheduler.instance)
            .subscribe(with: self) { owner, value in
                owner.onConfirm?(value)
                owner.dismiss(animated: true)
            }
            .disposed(by: disposeBag)
    }

    private func renderValidationResult(_ result: ColorValueInputValidationResult) {
        validationLabel.text = result.message
        validationLabel.isHidden = result.message == nil
        textField.textColor = result.isValid ? .label : .warningTextColor
        confirmButton.isEnabled = result.isValid
    }

    private func makeButton(title: String, backgroundColor: UIColor) -> UIButton {
        var configuration = UIButton.Configuration.filled()
        configuration.title = title
        configuration.baseBackgroundColor = backgroundColor
        configuration.baseForegroundColor = .white
        configuration.cornerStyle = .medium
        return UIButton(configuration: configuration)
    }
}

extension ColorValueInputViewController {

    @objc private func didChangeText() {
        viewModel.updateInputText(textField.text ?? "")
    }

    @objc private func didTapCancel() {
        dismiss(animated: true)
    }

    @objc private func didTapConfirm() {
        viewModel.confirmInput()
    }
}
