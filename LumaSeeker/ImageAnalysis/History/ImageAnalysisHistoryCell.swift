//
//  ImageAnalysisHistoryCell.swift
//  LumaSeeker
//
//  Created by Howard-Zjun on 2026/8/30.
//

import SnapKit
import UIKit

final class ImageAnalysisHistoryCell: UITableViewCell {

    private lazy var thumbnailImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.backgroundColor = .mainBackground
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.layer.cornerRadius = 10
        return imageView
    }()

    private lazy var colorsStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 6
        return stackView
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        configureView()
        configureConstraints()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(record: ImageAnalysisHistoryRecord) {
        thumbnailImageView.image = record.image
        renderColorSwatches(record.mainColors)
    }

    private func configureView() {
        backgroundColor = .contentBackground
        selectionStyle = .default
        contentView.addSubview(thumbnailImageView)
        contentView.addSubview(colorsStackView)
    }

    private func configureConstraints() {
        thumbnailImageView.snp.makeConstraints { make in
            make.leading.top.bottom.equalToSuperview().inset(12)
            make.size.equalTo(72)
        }
        colorsStackView.snp.makeConstraints { make in
            make.leading.equalTo(thumbnailImageView.snp.trailing).offset(12)
            make.trailing.equalToSuperview().inset(16)
            make.centerY.equalToSuperview()
        }
    }

    private func renderColorSwatches(_ colors: [RGBColorValue]) {
        colorsStackView.arrangedSubviews.forEach {
            colorsStackView.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }

        let displayedColors = Array(colors.prefix(10))
        var startIndex = 0
        while startIndex < displayedColors.count {
            let endIndex = min(startIndex + 5, displayedColors.count)
            let rowStackView = UIStackView()
            rowStackView.axis = .horizontal
            rowStackView.spacing = 6
            rowStackView.distribution = .fillEqually

            displayedColors[startIndex..<endIndex].forEach { color in
                let swatchView = UIView()
                swatchView.backgroundColor = color.color
                swatchView.layer.cornerRadius = 5
                swatchView.layer.borderWidth = 1
                swatchView.layer.borderColor = UIColor.detailTextColor.withAlphaComponent(0.2).cgColor
                rowStackView.addArrangedSubview(swatchView)
                swatchView.snp.makeConstraints { make in
                    make.height.equalTo(24)
                }
            }

            colorsStackView.addArrangedSubview(rowStackView)
            startIndex = endIndex
        }
    }

}
