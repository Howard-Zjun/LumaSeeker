//
//  ColorBoxView.swift
//  LightChaser
//

import SnapKit
import UIKit

final class ColorBoxView: UIView {

    private lazy var placeholderLabel: UILabel = {
        let label = UILabel()
        label.text = "Box 控件即将提供"
        label.font = .preferredFont(forTextStyle: .title3)
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        return label
    }()

    override init(frame: CGRect = .zero) {
        super.init(frame: frame)
        addSubview(placeholderLabel)
        placeholderLabel.snp.makeConstraints { make in
            make.center.equalToSuperview()
            make.leading.trailing.equalToSuperview().inset(24)
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}
