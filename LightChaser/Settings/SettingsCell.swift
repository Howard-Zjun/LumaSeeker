//
//  SettingsCell.swift
//  LightChaser
//
//  Created by Howard-Zjun on 2026/8/12.
//

import UIKit
import SnapKit

final class SettingsCell: UITableViewCell {

    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.textColor = .titleTextColor
        return label
    }()

    private lazy var detailLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.textColor = .detailTextColor
        label.textAlignment = .right
        return label
    }()

    private lazy var disclosureImageView: UIImageView = {
        let imageView = UIImageView(image: UIImage(systemName: "chevron.right"))
        imageView.tintColor = .detailTextColor
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()

    private lazy var trailingStackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [detailLabel, disclosureImageView])
        stackView.axis = .horizontal
        stackView.alignment = .center
        stackView.spacing = 8
        return stackView
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        configureView()
        configureHierarchy()
        configureConstraints()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(title: String, detail: String?, showsDisclosureIndicator: Bool) {
        titleLabel.text = title
        detailLabel.text = detail
        detailLabel.isHidden = detail == nil
        disclosureImageView.isHidden = !showsDisclosureIndicator
        selectionStyle = showsDisclosureIndicator ? .default : .none
    }
}

private extension SettingsCell {

    func configureView() {
        backgroundColor = .contentBackground
        accessoryType = .none
    }

    func configureHierarchy() {
        contentView.addSubview(titleLabel)
        contentView.addSubview(trailingStackView)
    }

    func configureConstraints() {
        titleLabel.snp.makeConstraints { make in
            make.leading.equalToSuperview().inset(16)
            make.centerY.equalToSuperview()
            make.trailing.lessThanOrEqualTo(trailingStackView.snp.leading).offset(-16)
        }
        trailingStackView.snp.makeConstraints { make in
            make.trailing.equalToSuperview().inset(16)
            make.centerY.equalToSuperview()
        }
        disclosureImageView.snp.makeConstraints { make in
            make.width.equalTo(8)
            make.height.equalTo(14)
        }
    }
}
