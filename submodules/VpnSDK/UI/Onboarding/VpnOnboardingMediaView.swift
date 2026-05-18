import AVFoundation
import UIKit

final class VpnOnboardingMediaView: UIView {
    var onFeatureSegmentChanged: ((Int) -> Void)?

    private let videoContainerView: UIView = {
        let view = UIView()
        view.backgroundColor = .black
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let fallbackView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let fallbackIconView: UIImageView = {
        let imageView = UIImageView(image: UIImage(systemName: "shield.lefthalf.filled"))
        imageView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: Constants.iconPointSize, weight: .semibold)
        imageView.tintColor = UIColor.white.withAlphaComponent(0.94)
        imageView.contentMode = .scaleAspectFit
        imageView.translatesAutoresizingMaskIntoConstraints = false
        return imageView
    }()

    private let fallbackCaptionLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 14, weight: .semibold)
        label.textColor = UIColor.white.withAlphaComponent(0.75)
        label.text = "vpGram"
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let fallbackGradientLayer = CAGradientLayer()
    private let playerLayer = AVPlayerLayer()

    private var player: AVPlayer?
    private var periodicTimeObserver: Any?
    private var playbackEndObserver: NSObjectProtocol?
    private var currentSegmentIndex: Int?

    override init(frame: CGRect) {
        super.init(frame: frame)
        configureUI()
        configurePlayer()
    }

    required init?(coder: NSCoder) {
        fatalError()
    }

    deinit {
        removePlayerObservers()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()

        guard let player else { return }
        if window == nil {
            player.pause()
        } else {
            emitSegmentIfNeeded(0)
            player.play()
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        playerLayer.frame = videoContainerView.bounds
        fallbackGradientLayer.frame = fallbackView.bounds
    }
}

private extension VpnOnboardingMediaView {
    enum Constants {
        static let cornerRadius: CGFloat = 16
        static let iconPointSize: CGFloat = 58
        static let progressObserverInterval: Double = 0.10
        static let segmentCount = 4
    }

    func configureUI() {
        layer.cornerRadius = Constants.cornerRadius
        layer.cornerCurve = .continuous
        clipsToBounds = true

        addSubview(videoContainerView)
        addSubview(fallbackView)
        fallbackView.addSubview(fallbackIconView)
        fallbackView.addSubview(fallbackCaptionLabel)

        NSLayoutConstraint.activate([
            videoContainerView.leadingAnchor.constraint(equalTo: leadingAnchor),
            videoContainerView.trailingAnchor.constraint(equalTo: trailingAnchor),
            videoContainerView.topAnchor.constraint(equalTo: topAnchor),
            videoContainerView.bottomAnchor.constraint(equalTo: bottomAnchor),

            fallbackView.leadingAnchor.constraint(equalTo: leadingAnchor),
            fallbackView.trailingAnchor.constraint(equalTo: trailingAnchor),
            fallbackView.topAnchor.constraint(equalTo: topAnchor),
            fallbackView.bottomAnchor.constraint(equalTo: bottomAnchor),

            fallbackIconView.centerXAnchor.constraint(equalTo: fallbackView.centerXAnchor),
            fallbackIconView.centerYAnchor.constraint(equalTo: fallbackView.centerYAnchor, constant: -12),

            fallbackCaptionLabel.centerXAnchor.constraint(equalTo: fallbackView.centerXAnchor),
            fallbackCaptionLabel.topAnchor.constraint(equalTo: fallbackIconView.bottomAnchor, constant: 12),
        ])

        fallbackGradientLayer.colors = [
            UIColor(red: 0.12, green: 0.18, blue: 0.30, alpha: 1.0).cgColor,
            UIColor(red: 0.24, green: 0.37, blue: 0.57, alpha: 1.0).cgColor
        ]
        fallbackGradientLayer.startPoint = CGPoint(x: 0, y: 0)
        fallbackGradientLayer.endPoint = CGPoint(x: 1, y: 1)
        fallbackView.layer.insertSublayer(fallbackGradientLayer, at: 0)

        playerLayer.videoGravity = .resizeAspectFill
        videoContainerView.layer.addSublayer(playerLayer)
    }

    func configurePlayer() {
        guard let videoURL = VpnStrings.resourceURL(named: "onboarding") else {
            fallbackView.isHidden = false
            return
        }

        let item = AVPlayerItem(url: videoURL)
        let player = AVPlayer(playerItem: item)
        player.isMuted = true
        player.actionAtItemEnd = .none

        self.player = player
        self.playerLayer.player = player
        fallbackView.isHidden = true

        addPlaybackObservers(for: item, player: player)
        emitSegmentIfNeeded(0, force: true)
    }

    func addPlaybackObservers(for item: AVPlayerItem, player: AVPlayer) {
        let interval = CMTime(seconds: Constants.progressObserverInterval, preferredTimescale: CMTimeScale(NSEC_PER_SEC))
        periodicTimeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] currentTime in
            self?.handleProgress(currentTime: currentTime)
        }

        playbackEndObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            self.emitSegmentIfNeeded(0, force: true)
            player.seek(to: .zero)
            player.play()
        }
    }

    func removePlayerObservers() {
        if let periodicTimeObserver, let player {
            player.removeTimeObserver(periodicTimeObserver)
            self.periodicTimeObserver = nil
        }
        if let playbackEndObserver {
            NotificationCenter.default.removeObserver(playbackEndObserver)
            self.playbackEndObserver = nil
        }
    }

    func handleProgress(currentTime: CMTime) {
        guard
            let duration = player?.currentItem?.duration.seconds,
            duration.isFinite,
            duration > 0
        else {
            return
        }

        let seconds = currentTime.seconds
        guard seconds.isFinite, seconds >= 0 else {
            return
        }

        let progress = min(max(seconds / duration, 0), 0.999_999)
        let segmentIndex = min(Constants.segmentCount - 1, Int(progress * Double(Constants.segmentCount)))
        emitSegmentIfNeeded(segmentIndex)
    }

    func emitSegmentIfNeeded(_ index: Int, force: Bool = false) {
        guard force || currentSegmentIndex != index else { return }
        currentSegmentIndex = index
        onFeatureSegmentChanged?(index)
    }
}
