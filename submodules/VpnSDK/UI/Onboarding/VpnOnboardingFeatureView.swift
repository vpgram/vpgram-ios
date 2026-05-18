import UIKit

final class VpnOnboardingFeatureView: UIView {
    private let backgroundView: UIView = {
        let view = UIView()
        view.backgroundColor = UIColor.white.withAlphaComponent(0)
        view.layer.cornerRadius = Constants.cornerRadius
        view.layer.cornerCurve = .continuous
        return view
    }()

    private let iconView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()

    private let textStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.alignment = .fill
        stack.distribution = .fill
        stack.spacing = Constants.titleToSubtitleSpacing
        return stack
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 17, weight: .semibold)
        label.textColor = .white
        label.numberOfLines = 1
        return label
    }()

    private let subtitleLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 16, weight: .regular)
        label.textColor = UIColor.white.withAlphaComponent(0.5)
        label.numberOfLines = 1
        return label
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        configureUI()
    }

    required init?(coder: NSCoder) {
        fatalError()
    }
}

// MARK: Public
extension VpnOnboardingFeatureView {
    func configure(icon: UIImage?, title: String, subtitle: String) {
        iconView.image = icon
        titleLabel.text = title
        subtitleLabel.text = subtitle
    }

    func setHighlighted(_ highlighted: Bool) {
        UIView.animate(withDuration: 0.2) {
            self.backgroundView.backgroundColor = UIColor.white.withAlphaComponent(highlighted ? 0.15 : 0.0)
        }
    }
}

// MARK: Private
private extension VpnOnboardingFeatureView {
    enum Constants {
        static let contentLeading: CGFloat = 28
        static let contentTrailing: CGFloat = 28
        static let iconSize: CGFloat = 24
        static let iconToTextSpacing: CGFloat = 16
        static let verticalInset: CGFloat = 9
        static let titleToSubtitleSpacing: CGFloat = 2
        static let cornerRadius: CGFloat = 12
        static let height: CGFloat = 60
    }

    func configureUI() {
        backgroundColor = .clear

        addSubview(backgroundView)
        backgroundView.addSubview(iconView)
        backgroundView.addSubview(textStack)

        textStack.addArrangedSubview(titleLabel)
        textStack.addArrangedSubview(subtitleLabel)

        backgroundView.translatesAutoresizingMaskIntoConstraints = false
        iconView.translatesAutoresizingMaskIntoConstraints = false
        textStack.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            backgroundView.leadingAnchor.constraint(equalTo: leadingAnchor),
            backgroundView.trailingAnchor.constraint(equalTo: trailingAnchor),
            backgroundView.topAnchor.constraint(equalTo: topAnchor),
            backgroundView.bottomAnchor.constraint(equalTo: bottomAnchor),

            iconView.leadingAnchor.constraint(equalTo: backgroundView.leadingAnchor, constant: Constants.contentLeading),
            iconView.centerYAnchor.constraint(equalTo: backgroundView.centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: Constants.iconSize),
            iconView.heightAnchor.constraint(equalToConstant: Constants.iconSize),

            textStack.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: Constants.iconToTextSpacing),
            textStack.trailingAnchor.constraint(equalTo: backgroundView.trailingAnchor, constant: -Constants.contentTrailing),
            textStack.topAnchor.constraint(equalTo: backgroundView.topAnchor, constant: Constants.verticalInset),
            textStack.bottomAnchor.constraint(equalTo: backgroundView.bottomAnchor, constant: -Constants.verticalInset)
        ])
    }
}
