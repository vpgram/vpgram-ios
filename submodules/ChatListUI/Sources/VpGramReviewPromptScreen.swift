import Foundation
import UIKit
import Display
import ComponentFlow
import ViewControllerComponent
import AccountContext
import SheetComponent
import ButtonComponent
import MultilineTextComponent
import GlobalControlPanelsContext

private final class VpGramReviewPromptSheetContentComponent: Component {
    typealias EnvironmentType = ViewControllerComponentContainer.Environment
    
    enum Stage: Equatable {
        case initial
        case appStore
    }
    
    let initialStage: Stage
    let onSkipInitial: () -> Void
    let onReportIssue: () -> Void
    let onShowAppStore: () -> Void
    let onSkipAppStore: () -> Void
    let onOpenAppStore: () -> Void
    let onClose: (Stage) -> Void
    
    init(
        initialStage: Stage,
        onSkipInitial: @escaping () -> Void,
        onReportIssue: @escaping () -> Void,
        onShowAppStore: @escaping () -> Void,
        onSkipAppStore: @escaping () -> Void,
        onOpenAppStore: @escaping () -> Void,
        onClose: @escaping (Stage) -> Void
    ) {
        self.initialStage = initialStage
        self.onSkipInitial = onSkipInitial
        self.onReportIssue = onReportIssue
        self.onShowAppStore = onShowAppStore
        self.onSkipAppStore = onSkipAppStore
        self.onOpenAppStore = onOpenAppStore
        self.onClose = onClose
    }
    
    static func ==(lhs: VpGramReviewPromptSheetContentComponent, rhs: VpGramReviewPromptSheetContentComponent) -> Bool {
        lhs.initialStage == rhs.initialStage
    }
    
    final class View: UIView {
        private let header = ComponentView<Empty>()
        private let title = ComponentView<Empty>()
        private let primaryButton = ComponentView<Empty>()
        private let secondaryButton = ComponentView<Empty>()
        private let tertiaryButton = ComponentView<Empty>()
        private let closeBadgeImageView = UIImageView()
        private let closeButton = UIButton(type: .custom)
        
        private var component: VpGramReviewPromptSheetContentComponent?
        private weak var state: EmptyComponentState?
        private var currentStage: Stage?
        
        override init(frame: CGRect) {
            super.init(frame: frame)
            
            self.closeBadgeImageView.isUserInteractionEnabled = false
            self.closeBadgeImageView.contentMode = .scaleAspectFit
            self.closeBadgeImageView.image = Constants.closeImage
            self.addSubview(self.closeBadgeImageView)
            
            self.closeButton.addTarget(self, action: #selector(self.closePressed), for: .touchUpInside)
            self.addSubview(self.closeButton)
        }
        
        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }
        
        @objc private func closePressed() {
            guard let component = self.component else {
                return
            }
            component.onClose(self.currentStage ?? .initial)
        }
        
        func update(component: VpGramReviewPromptSheetContentComponent, availableSize: CGSize, state: EmptyComponentState, environment: Environment<EnvironmentType>, transition: ComponentTransition) -> CGSize {
            self.component = component
            self.state = state
            if self.currentStage == nil {
                self.currentStage = component.initialStage
            }
            let stage = self.currentStage ?? .initial
            let environment = environment[EnvironmentType.self].value

            var contentHeight: CGFloat = Constants.initialContentTopInset
            
            let headerSize = self.header.update(
                transition: transition,
                component: AnyComponent(MultilineTextComponent(
                    text: .plain(NSAttributedString(
                        string: "ReviewPrompt.Header".localized,
                        font: Font.medium(17.0),
                        textColor: UIColor(rgb: 0x8E8E93)
                    )),
                    horizontalAlignment: .center,
                    maximumNumberOfLines: 1
                )),
                environment: {},
                containerSize: CGSize(width: availableSize.width - Constants.sideInset * 2.0, height: availableSize.height)
            )
            if let headerView = self.header.view {
                if headerView.superview == nil {
                    self.addSubview(headerView)
                }
                transition.setFrame(view: headerView, frame: CGRect(
                    origin: CGPoint(x: floor((availableSize.width - headerSize.width) * 0.5), y: contentHeight),
                    size: headerSize
                ))
            }
            let closeImageOrigin = CGPoint(
                x: availableSize.width - Constants.sideInset - Constants.closeImageSize.width,
                y: contentHeight + floor((headerSize.height - Constants.closeImageSize.height) * 0.5)
            )
            transition.setFrame(
                view: self.closeBadgeImageView,
                frame: CGRect(
                    origin: closeImageOrigin,
                    size: Constants.closeImageSize
                )
            )
            transition.setFrame(
                view: self.closeButton,
                frame: CGRect(
                    origin: CGPoint(
                        x: closeImageOrigin.x - floor((Constants.closeButtonHitSize.width - Constants.closeImageSize.width) * 0.5),
                        y: closeImageOrigin.y - floor((Constants.closeButtonHitSize.height - Constants.closeImageSize.height) * 0.5)
                    ),
                    size: Constants.closeButtonHitSize
                )
            )
            contentHeight += headerSize.height
            contentHeight += Constants.headerToTitleSpacing
            
            let titleKey: String
            let primaryTitleKey: String
            let secondaryTitleKey: String
            let tertiaryTitleKey: String?
            
            switch stage {
            case .initial:
                titleKey = "ReviewPrompt.Initial.Title"
                primaryTitleKey = "ReviewPrompt.Initial.Positive"
                secondaryTitleKey = "ReviewPrompt.Initial.Negative"
                tertiaryTitleKey = "ReviewPrompt.NotNow"
            case .appStore:
                titleKey = "ReviewPrompt.AppStore.Title"
                primaryTitleKey = "ReviewPrompt.AppStore.Action"
                secondaryTitleKey = "ReviewPrompt.NotNow"
                tertiaryTitleKey = nil
            }
            
            let titleSize = self.title.update(
                transition: transition,
                component: AnyComponent(MultilineTextComponent(
                    text: .plain(NSAttributedString(
                        string: titleKey.localized,
                        font: Font.semibold(28.0),
                        textColor: environment.theme.list.itemPrimaryTextColor
                    )),
                    horizontalAlignment: .center,
                    maximumNumberOfLines: 0
                )),
                environment: {},
                containerSize: CGSize(width: availableSize.width - Constants.sideInset * 2.0, height: availableSize.height)
            )
            if let titleView = self.title.view {
                if titleView.superview == nil {
                    self.addSubview(titleView)
                }
                transition.setFrame(view: titleView, frame: CGRect(
                    origin: CGPoint(x: floor((availableSize.width - titleSize.width) * 0.5), y: contentHeight),
                    size: titleSize
                ))
            }
            contentHeight += titleSize.height
            contentHeight += Constants.titleToPrimaryButtonSpacing
            
            let primaryButtonSize = self.primaryButton.update(
                transition: transition,
                component: AnyComponent(ButtonComponent(
                    background: ButtonComponent.Background(
                        style: .legacy,
                        color: environment.theme.list.itemAccentColor,
                        foreground: environment.theme.list.itemCheckColors.foregroundColor,
                        pressedColor: environment.theme.list.itemAccentColor.withMultipliedAlpha(0.8),
                        cornerRadius: Constants.buttonCornerRadius
                    ),
                    content: AnyComponentWithIdentity(
                        id: primaryTitleKey,
                        component: AnyComponent(Text(
                            text: primaryTitleKey.localized,
                            font: Font.semibold(17.0),
                            color: environment.theme.list.itemCheckColors.foregroundColor
                        ))
                    ),
                    action: { [weak self] in
                        guard let self, let component = self.component else {
                            return
                        }
                        switch self.currentStage ?? .initial {
                        case .initial:
                            self.currentStage = .appStore
                            component.onShowAppStore()
                            self.state?.updated(transition: ComponentTransition(animation: .curve(duration: 0.25, curve: .easeInOut)))
                        case .appStore:
                            component.onOpenAppStore()
                        }
                    }
                )),
                environment: {},
                containerSize: CGSize(width: availableSize.width - Constants.buttonSideInset * 2.0, height: Constants.buttonHeight)
            )
            if let primaryButtonView = self.primaryButton.view {
                if primaryButtonView.superview == nil {
                    self.addSubview(primaryButtonView)
                }
                transition.setFrame(view: primaryButtonView, frame: CGRect(
                    origin: CGPoint(x: Constants.buttonSideInset, y: contentHeight),
                    size: primaryButtonSize
                ))
            }
            contentHeight += primaryButtonSize.height
            contentHeight += Constants.buttonSpacing
            
            let secondaryButtonSize = self.secondaryButton.update(
                transition: transition,
                component: AnyComponent(ButtonComponent(
                    background: ButtonComponent.Background(
                        style: .legacy,
                        color: Constants.secondaryButtonBackgroundColor,
                        foreground: Constants.secondaryButtonTextColor,
                        pressedColor: Constants.secondaryButtonBackgroundColor.withMultipliedAlpha(0.8),
                        cornerRadius: Constants.buttonCornerRadius
                    ),
                    content: AnyComponentWithIdentity(
                        id: secondaryTitleKey,
                        component: AnyComponent(Text(
                            text: secondaryTitleKey.localized,
                            font: Font.semibold(17.0),
                            color: Constants.secondaryButtonTextColor
                        ))
                    ),
                    action: { [weak self] in
                        guard let self, let component = self.component else {
                            return
                        }
                        switch self.currentStage ?? .initial {
                        case .initial:
                            component.onReportIssue()
                        case .appStore:
                            component.onSkipAppStore()
                        }
                    }
                )),
                environment: {},
                containerSize: CGSize(width: availableSize.width - Constants.buttonSideInset * 2.0, height: Constants.buttonHeight)
            )
            if let secondaryButtonView = self.secondaryButton.view {
                if secondaryButtonView.superview == nil {
                    self.addSubview(secondaryButtonView)
                }
                transition.setFrame(view: secondaryButtonView, frame: CGRect(
                    origin: CGPoint(x: Constants.buttonSideInset, y: contentHeight),
                    size: secondaryButtonSize
                ))
            }
            contentHeight += secondaryButtonSize.height
            
            if let tertiaryTitleKey {
                contentHeight += Constants.buttonSpacing
                let tertiaryButtonSize = self.tertiaryButton.update(
                    transition: transition,
                    component: AnyComponent(ButtonComponent(
                        background: ButtonComponent.Background(
                            style: .legacy,
                            color: Constants.secondaryButtonBackgroundColor,
                            foreground: Constants.secondaryButtonTextColor,
                            pressedColor: Constants.secondaryButtonBackgroundColor.withMultipliedAlpha(0.8),
                            cornerRadius: Constants.buttonCornerRadius
                        ),
                        content: AnyComponentWithIdentity(
                            id: tertiaryTitleKey,
                            component: AnyComponent(Text(
                                text: tertiaryTitleKey.localized,
                                font: Font.semibold(17.0),
                                color: Constants.secondaryButtonTextColor
                            ))
                        ),
                        action: { [weak self] in
                            guard let self, let component = self.component else {
                                return
                            }
                            component.onSkipInitial()
                        }
                    )),
                    environment: {},
                    containerSize: CGSize(width: availableSize.width - Constants.buttonSideInset * 2.0, height: Constants.buttonHeight)
                )
                if let tertiaryButtonView = self.tertiaryButton.view {
                    if tertiaryButtonView.superview == nil {
                        self.addSubview(tertiaryButtonView)
                    }
                    transition.setFrame(view: tertiaryButtonView, frame: CGRect(
                        origin: CGPoint(x: Constants.buttonSideInset, y: contentHeight),
                        size: tertiaryButtonSize
                    ))
                    tertiaryButtonView.isHidden = false
                }
                contentHeight += tertiaryButtonSize.height
            } else {
                self.tertiaryButton.view?.isHidden = true
            }
            
            contentHeight += Constants.bottomInset + environment.safeInsets.bottom
            return CGSize(width: availableSize.width, height: contentHeight)
        }
    }
    
    func makeView() -> View {
        View(frame: CGRect())
    }
    
    func update(view: View, availableSize: CGSize, state: EmptyComponentState, environment: Environment<EnvironmentType>, transition: ComponentTransition) -> CGSize {
        view.update(component: self, availableSize: availableSize, state: state, environment: environment, transition: transition)
    }
}

private final class VpGramReviewPromptScreenComponent: Component {
    typealias EnvironmentType = ViewControllerComponentContainer.Environment
    
    let context: AccountContext
    let onSkipInitial: () -> Void
    let onReportIssue: () -> Void
    let onSkipAppStore: () -> Void
    let onOpenAppStore: () -> Void
    
    init(
        context: AccountContext,
        onSkipInitial: @escaping () -> Void,
        onReportIssue: @escaping () -> Void,
        onSkipAppStore: @escaping () -> Void,
        onOpenAppStore: @escaping () -> Void
    ) {
        self.context = context
        self.onSkipInitial = onSkipInitial
        self.onReportIssue = onReportIssue
        self.onSkipAppStore = onSkipAppStore
        self.onOpenAppStore = onOpenAppStore
    }
    
    static func ==(lhs: VpGramReviewPromptScreenComponent, rhs: VpGramReviewPromptScreenComponent) -> Bool {
        lhs.context === rhs.context
    }
    
    final class View: UIView {
        private let sheet = ComponentView<(ViewControllerComponentContainer.Environment, SheetComponentEnvironment)>()
        private let sheetAnimateOut = ActionSlot<Action<Void>>()
        
        private var component: VpGramReviewPromptScreenComponent?
        private var environment: EnvironmentType?
        
        override init(frame: CGRect) {
            super.init(frame: frame)
        }
        
        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }
        
        func update(component: VpGramReviewPromptScreenComponent, availableSize: CGSize, state: EmptyComponentState, environment: Environment<ViewControllerComponentContainer.Environment>, transition: ComponentTransition) -> CGSize {
            self.component = component
            
            let environment = environment[ViewControllerComponentContainer.Environment.self].value
            self.environment = environment
            
            let sheetEnvironment = SheetComponentEnvironment(
                metrics: environment.metrics,
                deviceMetrics: environment.deviceMetrics,
                isDisplaying: environment.isVisible,
                isCentered: environment.metrics.widthClass == .regular,
                hasInputHeight: !environment.inputHeight.isZero,
                regularMetricsSize: CGSize(width: 430.0, height: 900.0),
                dismiss: { _ in
                }
            )
            
            let animateOutAndDismiss: (@escaping () -> Void) -> Void = { [weak self] completion in
                guard let self else {
                    return
                }
                self.sheetAnimateOut.invoke(Action { _ in
                    if let controller = environment.controller() {
                        controller.dismiss(completion: nil)
                    }
                    completion()
                })
            }
            
            let _ = self.sheet.update(
                transition: transition,
                component: AnyComponent(SheetComponent(
                    content: AnyComponent(VpGramReviewPromptSheetContentComponent(
                        initialStage: .initial,
                        onSkipInitial: {
                            animateOutAndDismiss {
                                component.onSkipInitial()
                            }
                        },
                        onReportIssue: {
                            animateOutAndDismiss {
                                component.onReportIssue()
                            }
                        },
                        onShowAppStore: {
                        },
                        onSkipAppStore: {
                            animateOutAndDismiss {
                                component.onSkipAppStore()
                            }
                        },
                        onOpenAppStore: {
                            animateOutAndDismiss {
                                component.onOpenAppStore()
                            }
                        },
                        onClose: { stage in
                            animateOutAndDismiss {
                                switch stage {
                                case .initial:
                                    component.onSkipInitial()
                                case .appStore:
                                    component.onSkipAppStore()
                                }
                            }
                        }
                    )),
                    style: .glass,
                    backgroundColor: .color(environment.theme.list.modalBlocksBackgroundColor),
                    isScrollEnabled: false,
                    animateOut: self.sheetAnimateOut
                )),
                environment: {
                    environment
                    sheetEnvironment
                },
                containerSize: availableSize
            )
            if let sheetView = self.sheet.view {
                if sheetView.superview == nil {
                    self.addSubview(sheetView)
                }
                transition.setFrame(view: sheetView, frame: CGRect(origin: CGPoint(), size: availableSize))
            }
            
            return availableSize
        }
    }
    
    func makeView() -> View {
        View(frame: CGRect())
    }
    
    func update(view: View, availableSize: CGSize, state: EmptyComponentState, environment: Environment<ViewControllerComponentContainer.Environment>, transition: ComponentTransition) -> CGSize {
        view.update(component: self, availableSize: availableSize, state: state, environment: environment, transition: transition)
    }
}

final class VpGramReviewPromptScreen: ViewControllerComponentContainer {
    init(
        context: AccountContext,
        onSkipInitial: @escaping () -> Void,
        onReportIssue: @escaping () -> Void,
        onSkipAppStore: @escaping () -> Void,
        onOpenAppStore: @escaping () -> Void
    ) {
        super.init(context: context, component: VpGramReviewPromptScreenComponent(
            context: context,
            onSkipInitial: onSkipInitial,
            onReportIssue: onReportIssue,
            onSkipAppStore: onSkipAppStore,
            onOpenAppStore: onOpenAppStore
        ), navigationBarAppearance: .none)
        
        self.statusBar.statusBarStyle = .Ignore
        self.navigationPresentation = .flatModal
        self.blocksBackgroundWhenInOverlay = true
    }
    
    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        self.view.disablesInteractiveModalDismiss = true
    }
}

private enum Constants {
    static let sideInset: CGFloat = 24.0
    static let buttonSideInset: CGFloat = 24.0
    static let buttonSpacing: CGFloat = 8.0
    static let initialContentTopInset: CGFloat = 24.0
    static let headerToTitleSpacing: CGFloat = 24.0
    static let titleToPrimaryButtonSpacing: CGFloat = 32.0
    static let bottomInset: CGFloat = 24.0
    static let buttonHeight: CGFloat = 50.0
    static let buttonCornerRadius: CGFloat = 12.0
    static let closeImageSize = CGSize(width: 16.0, height: 16.0)
    static let closeButtonHitSize = CGSize(width: 28.0, height: 28.0)
    static let secondaryButtonBackgroundColor = UIColor(rgb: 0x007AFF, alpha: 0.1)
    static let secondaryButtonTextColor = UIColor(rgb: 0x007AFF)
    static let closeImageName = "VpGram/BannerCross"
    static let closeImage = UIImage(bundleImageName: closeImageName)
}
