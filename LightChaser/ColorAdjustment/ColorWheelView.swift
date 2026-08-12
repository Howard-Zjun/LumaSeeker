//
//  ColorWheelView.swift
//  LightChaser
//

import SnapKit
import UIKit

final class ColorWheelView: UIView {

    private lazy var imageView: UIImageView = {
        let imageView = UIImageView(image: UIImage(named: "HSIBg"))
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()

    override init(frame: CGRect = .zero) {
        super.init(frame: frame)
        addSubview(imageView)
        imageView.snp.makeConstraints { make in
            make.center.equalToSuperview()
            make.leading.trailing.equalToSuperview().inset(24)
            make.height.equalTo(imageView.snp.width)
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}
