import UIKit

final class VpnOnboardingView: UIView {
    var onDismissTap: (() -> Void)?

    private let backgroundImageView: UIImageView = {
        let imageView = UIImageView(image: VpnStrings.image(named: "onboarding_background"))
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.translatesAutoresizingMaskIntoConstraints = false
        return imageView
    }()

    private let scrollView: UIScrollView = {
        let view = UIScrollView()
        view.alwaysBounceVertical = true
        view.showsVerticalScrollIndicator = false
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let contentView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 28, weight: .semibold)
        label.textColor = .white
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()

    private let subtitleLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 17, weight: .regular)
        label.textColor = UIColor.white.withAlphaComponent(0.85)
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()

    private let mediaView = VpnOnboardingMediaView()

    private let featuresStack = UIStackView()

    private let hintLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 15, weight: .medium)
        label.textColor = UIColor.white.withAlphaComponent(0.7)
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()

    private var featureViews: [VpnOnboardingFeatureView] = []
    private var highlightedFeatureIndex: Int?

    override init(frame: CGRect) {
        super.init(frame: frame)
        configureUI()
    }

    required init?(coder: NSCoder) {
        fatalError()
    }
}

// MARK: Public
extension VpnOnboardingView {
    func setHighlightedFeature(index: Int?) {
        guard highlightedFeatureIndex != index else { return }
        highlightedFeatureIndex = index
        for (idx, view) in featureViews.enumerated() {
            view.setHighlighted(idx == index)
        }
    }
}

// MARK: Private
private extension VpnOnboardingView {
    enum Constants {
        static let horizontalInset: CGFloat = 24
        static let featureScreenInset: CGFloat = 8
        static let topInset: CGFloat = 24
        static let bottomInset: CGFloat = 24
        static let titleToSubtitleSpacing: CGFloat = 6
        static let subtitleToMediaSpacing: CGFloat = 24
        static let mediaToFeaturesSpacing: CGFloat = 24
        static let featureSpacing: CGFloat = 12
        static let featureHeight: CGFloat = 60
        static let mediaHeight: CGFloat = 230
        static let hintTopSpacing: CGFloat = 20
    }

    func configureUI() {
        backgroundColor = .black

        let tap = UITapGestureRecognizer(target: self, action: #selector(handleDismissTap))
        addGestureRecognizer(tap)

        addSubview(backgroundImageView)
        addSubview(scrollView)
        addSubview(hintLabel)
        scrollView.addSubview(contentView)
        contentView.addSubview(titleLabel)
        contentView.addSubview(subtitleLabel)
        contentView.addSubview(mediaView)
        contentView.addSubview(featuresStack)

        featuresStack.axis = .vertical
        featuresStack.alignment = .fill
        featuresStack.distribution = .fill
        featuresStack.spacing = Constants.featureSpacing
        mediaView.onFeatureSegmentChanged = { [weak self] index in
            self?.setHighlightedFeature(index: index)
        }

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        mediaView.translatesAutoresizingMaskIntoConstraints = false
        featuresStack.translatesAutoresizingMaskIntoConstraints = false
        hintLabel.translatesAutoresizingMaskIntoConstraints = false

        titleLabel.setContentCompressionResistancePriority(.required, for: .vertical)
        subtitleLabel.setContentCompressionResistancePriority(.required, for: .vertical)
        hintLabel.setContentCompressionResistancePriority(.required, for: .vertical)

        NSLayoutConstraint.activate([
            backgroundImageView.leadingAnchor.constraint(equalTo: leadingAnchor),
            backgroundImageView.trailingAnchor.constraint(equalTo: trailingAnchor),
            backgroundImageView.topAnchor.constraint(equalTo: topAnchor),
            backgroundImageView.bottomAnchor.constraint(equalTo: bottomAnchor),

            scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            scrollView.topAnchor.constraint(equalTo: topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: hintLabel.topAnchor),

            hintLabel.leadingAnchor.constraint(equalTo: safeAreaLayoutGuide.leadingAnchor, constant: Constants.horizontalInset),
            hintLabel.trailingAnchor.constraint(equalTo: safeAreaLayoutGuide.trailingAnchor, constant: -Constants.horizontalInset),
            hintLabel.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor, constant: -Constants.bottomInset),

            contentView.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            contentView.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            contentView.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            contentView.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor),
            contentView.heightAnchor.constraint(greaterThanOrEqualTo: scrollView.frameLayoutGuide.heightAnchor),

            titleLabel.leadingAnchor.constraint(equalTo: contentView.safeAreaLayoutGuide.leadingAnchor, constant: Constants.horizontalInset),
            titleLabel.trailingAnchor.constraint(equalTo: contentView.safeAreaLayoutGuide.trailingAnchor, constant: -Constants.horizontalInset),
            titleLabel.topAnchor.constraint(equalTo: contentView.safeAreaLayoutGuide.topAnchor, constant: Constants.topInset),

            subtitleLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            subtitleLabel.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),
            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: Constants.titleToSubtitleSpacing),

            mediaView.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            mediaView.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),
            mediaView.topAnchor.constraint(equalTo: subtitleLabel.bottomAnchor, constant: Constants.subtitleToMediaSpacing),
            mediaView.heightAnchor.constraint(equalToConstant: Constants.mediaHeight),

            featuresStack.leadingAnchor.constraint(equalTo: contentView.safeAreaLayoutGuide.leadingAnchor, constant: Constants.featureScreenInset),
            featuresStack.trailingAnchor.constraint(equalTo: contentView.safeAreaLayoutGuide.trailingAnchor, constant: -Constants.featureScreenInset),
            featuresStack.topAnchor.constraint(equalTo: mediaView.bottomAnchor, constant: Constants.mediaToFeaturesSpacing),
            featuresStack.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: 10)
        ])

        let featureRows = [
            ("VpnOnboarding.Feature1.Title", "VpnOnboarding.Feature1.Subtitle", "icon_toggle_right"),
            ("VpnOnboarding.Feature2.Title", "VpnOnboarding.Feature2.Subtitle", "icon_toggle_left"),
            ("VpnOnboarding.Feature3.Title", "VpnOnboarding.Feature3.Subtitle", "icon_thumbs_up"),
            ("VpnOnboarding.Feature4.Title", "VpnOnboarding.Feature4.Subtitle", "icon_power"),
        ]

        for row in featureRows {
            let featureView = VpnOnboardingFeatureView()
            featureView.translatesAutoresizingMaskIntoConstraints = false
            featureView.configure(
                icon: VpnStrings.image(named: row.2),
                title: row.0.localized,
                subtitle: row.1.localized
            )
            featureView.heightAnchor.constraint(equalToConstant: Constants.featureHeight).isActive = true
            featuresStack.addArrangedSubview(featureView)
            featureViews.append(featureView)
        }

        setHighlightedFeature(index: 0)

        titleLabel.text = "VpnOnboarding.Title".localized
        subtitleLabel.text = "VpnOnboarding.Subtitle".localized
        hintLabel.text = "VpnOnboarding.BottomHint".localized
    }

    @objc
    func handleDismissTap() {
        UIView.animate(withDuration: 0.25, animations: {
            self.alpha = 0
        }, completion: { [weak self] _ in
            self?.onDismissTap?()
        })
    }
}
