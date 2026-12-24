import SwiftUI
import UIKit

// iOS 16 compatibility shims for APIs introduced in iOS 17/18/26.
// The app deployment target is iOS 16.0; these stand-ins keep call sites
// unchanged while degrading gracefully (mostly visual effects).

// MARK: - ContentUnavailableView (iOS 17)

struct ContentUnavailableView<Label: View, Description: View, Actions: View>: View {
    private let label: Label
    private let description: Description
    private let actions: Actions

    init(
        @ViewBuilder label: () -> Label,
        @ViewBuilder description: () -> Description,
        @ViewBuilder actions: () -> Actions
    ) {
        self.label = label()
        self.description = description()
        self.actions = actions()
    }

    var body: some View {
        VStack(spacing: 12) {
            label
                .font(.title2.weight(.semibold))
                .multilineTextAlignment(.center)
            description
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            actions
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(24)
    }
}

extension ContentUnavailableView where Actions == EmptyView {
    init(
        @ViewBuilder label: () -> Label,
        @ViewBuilder description: () -> Description
    ) {
        self.init(label: label, description: description, actions: { EmptyView() })
    }
}

extension ContentUnavailableView where Description == EmptyView, Actions == EmptyView {
    init(@ViewBuilder label: () -> Label) {
        self.init(label: label, description: { EmptyView() }, actions: { EmptyView() })
    }
}

extension ContentUnavailableView where Label == SwiftUI.Label<Text, Image>, Description == Text?, Actions == EmptyView {
    init(
        _ titleKey: LocalizedStringKey,
        systemImage: String,
        description: Text? = nil
    ) {
        self.init(
            label: { SwiftUI.Label(titleKey, systemImage: systemImage) },
            description: { description },
            actions: { EmptyView() }
        )
    }
}

extension ContentUnavailableView where Label == SwiftUI.Label<Text, Image>, Description == Text, Actions == EmptyView {
    static func search(text: String) -> ContentUnavailableView {
        ContentUnavailableView(
            label: {
                SwiftUI.Label {
                    Text(verbatim: "No Results")
                } icon: {
                    Image(systemName: "magnifyingglass")
                }
            },
            description: {
                Text(verbatim: "No results for \"\(text)\"")
            },
            actions: { EmptyView() }
        )
    }
}

// MARK: - Liquid Glass (iOS 26)

struct GlassEffectContainer<Content: View>: View {
    private let content: Content

    init(spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
    }
}

struct IOS16GlassButtonStyle: ButtonStyle {
    var prominent: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                prominent
                    ? AnyShapeStyle(Color.accentColor.opacity(configuration.isPressed ? 0.75 : 0.9))
                    : AnyShapeStyle(.ultraThinMaterial),
                in: Capsule()
            )
            .foregroundColor(prominent ? .white : .primary)
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}

extension ButtonStyle where Self == IOS16GlassButtonStyle {
    static var glass: IOS16GlassButtonStyle { IOS16GlassButtonStyle(prominent: false) }
    static var glassProminent: IOS16GlassButtonStyle { IOS16GlassButtonStyle(prominent: true) }
}

// MARK: - Scroll geometry / phase (iOS 18)

struct ScrollGeometry: Equatable {
    var contentOffset: CGPoint
    var contentSize: CGSize
    var contentInsets: EdgeInsets
    var containerSize: CGSize
    var visibleRect: CGRect
}

enum ScrollPhase: Equatable {
    case idle
    case tracking
    case interacting
    case decelerating
    case animating
}

// MARK: - Shim parameter types

struct IOS16ScrollTargetBehavior {
    static let viewAligned = IOS16ScrollTargetBehavior()
    static let paging = IOS16ScrollTargetBehavior()
}

struct IOS16ScrollAnchor {
    static let top = IOS16ScrollAnchor()
    static let center = IOS16ScrollAnchor()
    static let bottom = IOS16ScrollAnchor()
}

struct IOS16ScrollBounceBehavior {
    static let automatic = IOS16ScrollBounceBehavior()
    static let always = IOS16ScrollBounceBehavior()
    static let basedOnSize = IOS16ScrollBounceBehavior()
}

enum IOS16ContentMarginPlacement {
    case scrollContent
    case scrollIndicators
}

enum IOS16ToolbarBar {
    case tabBar
    case navigationBar
    case bottomBar
}

struct IOS16NavigationTransition {
    static func zoom<ID: Hashable>(sourceID: ID, in namespace: Namespace.ID) -> IOS16NavigationTransition {
        IOS16NavigationTransition()
    }
}

struct IOS16PresentationContentInteraction {
    static let automatic = IOS16PresentationContentInteraction()
    static let resizes = IOS16PresentationContentInteraction()
    static let scrolls = IOS16PresentationContentInteraction()
}

// MARK: - onChange overloads (iOS 17 signatures)

private struct IOS16OnChangeModifier<Value: Equatable>: ViewModifier {
    let value: Value
    let initial: Bool
    let action: (Value, Value) -> Void
    @State private var previous: Value?

    func body(content: Content) -> some View {
        content
            .onAppear {
                if initial {
                    action(value, value)
                }
                previous = value
            }
            .onChange(of: value) { newValue in
                action(previous ?? newValue, newValue)
                previous = newValue
            }
    }
}

// MARK: - onGeometryChange (iOS 18)

private struct IOS16GeometryChangeModifier<Value: Equatable>: ViewModifier {
    let transform: (GeometryProxy) -> Value
    let action: (Value) -> Void

    func body(content: Content) -> some View {
        content.background(
            GeometryReader { proxy in
                let value = transform(proxy)
                Color.clear
                    .onAppear { action(value) }
                    .onChange(of: value) { newValue in
                        action(newValue)
                    }
            }
        )
    }
}

// MARK: - onScrollGeometryChange / onScrollPhaseChange (iOS 18)

private final class IOS16ScrollObserverView: UIView {
    var onGeometry: ((ScrollGeometry) -> Void)?
    var onPhase: ((ScrollPhase) -> Void)?
    private weak var scrollView: UIScrollView?
    private var observation: NSKeyValueObservation?
    private var lastPhase: ScrollPhase = .idle

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard window != nil else { return }
        DispatchQueue.main.async { [weak self] in
            self?.attach()
        }
    }

    private func attach() {
        guard scrollView == nil else { return }
        var candidate = superview
        while let view = candidate, !(view is UIScrollView) {
            candidate = view.superview
        }
        guard let found = candidate as? UIScrollView else { return }
        scrollView = found
        emit()
        observation = found.observe(\.contentOffset, options: [.new]) { [weak self] _, _ in
            DispatchQueue.main.async {
                self?.emit()
            }
        }
    }

    private func emit() {
        guard let scrollView else { return }
        let insets = scrollView.adjustedContentInset
        let geometry = ScrollGeometry(
            contentOffset: scrollView.contentOffset,
            contentSize: scrollView.contentSize,
            contentInsets: EdgeInsets(
                top: insets.top,
                leading: insets.left,
                bottom: insets.bottom,
                trailing: insets.right
            ),
            containerSize: scrollView.bounds.size,
            visibleRect: CGRect(origin: scrollView.contentOffset, size: scrollView.bounds.size)
        )
        onGeometry?(geometry)
        let phase: ScrollPhase
        if scrollView.isTracking {
            phase = .tracking
        } else if scrollView.isDragging {
            phase = .interacting
        } else if scrollView.isDecelerating {
            phase = .decelerating
        } else {
            phase = .idle
        }
        if phase != lastPhase {
            let old = lastPhase
            lastPhase = phase
            _ = old
            onPhase?(phase)
        }
    }
}

private struct IOS16ScrollGeometryReader<Value: Equatable>: UIViewRepresentable {
    let transform: (ScrollGeometry) -> Value
    let action: (Value, Value) -> Void
    let phaseAction: ((ScrollPhase, ScrollPhase) -> Void)?

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    final class Coordinator {
        var lastValue: Value?
        var lastPhase: ScrollPhase = .idle
    }

    func makeUIView(context: Context) -> IOS16ScrollObserverView {
        let view = IOS16ScrollObserverView()
        view.isUserInteractionEnabled = false
        configure(view, context: context)
        return view
    }

    func updateUIView(_ view: IOS16ScrollObserverView, context: Context) {
        configure(view, context: context)
    }

    private func configure(_ view: IOS16ScrollObserverView, context: Context) {
        let coordinator = context.coordinator
        view.onGeometry = { geometry in
            let value = transform(geometry)
            if coordinator.lastValue != value {
                let old = coordinator.lastValue ?? value
                coordinator.lastValue = value
                action(old, value)
            }
        }
        view.onPhase = { phase in
            let old = coordinator.lastPhase
            coordinator.lastPhase = phase
            phaseAction?(old, phase)
        }
    }
}

// MARK: - View modifier shims

extension View {
    // onChange with old/new values (iOS 17)
    func onChange<Value: Equatable>(
        of value: Value,
        initial: Bool = false,
        perform action: @escaping (Value, Value) -> Void
    ) -> some View {
        modifier(IOS16OnChangeModifier(value: value, initial: initial, action: action))
    }

    // onChange with no values (iOS 17)
    func onChange<Value: Equatable>(
        of value: Value,
        initial: Bool = false,
        perform action: @escaping () -> Void
    ) -> some View {
        modifier(
            IOS16OnChangeModifier(value: value, initial: initial) { _, _ in
                action()
            }
        )
    }

    func onGeometryChange<Value: Equatable>(
        for type: Value.Type,
        of transform: @escaping (GeometryProxy) -> Value,
        action: @escaping (Value) -> Void
    ) -> some View {
        modifier(IOS16GeometryChangeModifier(transform: transform, action: action))
    }

    func onScrollGeometryChange<Value: Equatable>(
        for type: Value.Type,
        of transform: @escaping (ScrollGeometry) -> Value,
        action: @escaping (Value, Value) -> Void
    ) -> some View {
        background(
            IOS16ScrollGeometryReader(
                transform: transform,
                action: action,
                phaseAction: nil
            )
        )
    }

    func onScrollPhaseChange(
        _ action: @escaping (ScrollPhase, ScrollPhase) -> Void
    ) -> some View {
        background(
            IOS16ScrollGeometryReader<Int>(
                transform: { _ in 0 },
                action: { _, _ in },
                phaseAction: action
            )
        )
    }

    // Toolbar / tab bar (iOS 18/26)
    func sharedBackgroundVisibility(_ visibility: Visibility) -> some View {
        self
    }

    @ViewBuilder
    func toolbarVisibility(
        _ visibility: Visibility,
        for bar: IOS16ToolbarBar
    ) -> some View {
        switch bar {
        case .tabBar:
            toolbar(visibility, for: .tabBar)
        case .navigationBar:
            toolbar(visibility, for: .navigationBar)
        case .bottomBar:
            toolbar(visibility, for: .bottomBar)
        }
    }

    // Scroll modifiers (iOS 17)
    func scrollTargetLayout(isEnabled: Bool = true) -> some View {
        self
    }

    func scrollTargetBehavior(_ behavior: IOS16ScrollTargetBehavior) -> some View {
        self
    }

    func scrollClipDisabled(_ disabled: Bool = true) -> some View {
        self
    }

    func defaultScrollAnchor(_ anchor: IOS16ScrollAnchor) -> some View {
        self
    }

    func scrollBounceBehavior(_ behavior: IOS16ScrollBounceBehavior) -> some View {
        self
    }

    @ViewBuilder
    func contentMargins(
        _ edges: Edge.Set,
        _ length: CGFloat?,
        for placement: IOS16ContentMarginPlacement
    ) -> some View {
        if placement == .scrollContent, let length {
            padding(edges, length)
        } else {
            self
        }
    }

    func safeAreaPadding(_ edges: Edge.Set, _ length: CGFloat? = nil) -> some View {
        padding(edges, length)
    }

    func safeAreaPadding(_ length: CGFloat) -> some View {
        padding(length)
    }

    func containerRelativeFrame(
        _ axes: Axis.Set,
        alignment: Alignment = .center,
        _ length: @escaping (CGFloat, Axis) -> CGFloat = { dimension, _ in dimension }
    ) -> some View {
        let screen = UIScreen.main.bounds.size
        return frame(
            width: axes.contains(.horizontal) ? length(screen.width, .horizontal) : nil,
            height: axes.contains(.vertical) ? length(screen.height, .vertical) : nil,
            alignment: alignment
        )
    }

    // Navigation transitions (iOS 18)
    func navigationTransition(_ transition: IOS16NavigationTransition) -> some View {
        self
    }

    func matchedTransitionSource<ID: Hashable>(
        id: ID,
        in namespace: Namespace.ID
    ) -> some View {
        self
    }

    // Presentation (iOS 16.4)
    func presentationBackground<S: ShapeStyle>(_ style: S) -> some View {
        self
    }

    func presentationContentInteraction(
        _ interaction: IOS16PresentationContentInteraction
    ) -> some View {
        self
    }

    func presentationCornerRadius(_ radius: CGFloat?) -> some View {
        self
    }

    // Searchable with presentation binding (iOS 17)
    func searchable(
        text: Binding<String>,
        isPresented: Binding<Bool>,
        placement: SearchFieldPlacement = .automatic,
        prompt: LocalizedStringKey
    ) -> some View {
        searchable(text: text, placement: placement, prompt: prompt)
    }
}

// MARK: - Animation presets (iOS 17)

extension Animation {
    static func smooth(duration: TimeInterval = 0.5, extraBounce: Double = 0) -> Animation {
        .easeInOut(duration: duration)
    }

    static func snappy(duration: TimeInterval = 0.5, extraBounce: Double = 0) -> Animation {
        .easeInOut(duration: duration)
    }

    static func bouncy(duration: TimeInterval = 0.5, extraBounce: Double = 0) -> Animation {
        .spring(response: duration, dampingFraction: 0.7)
    }
}

extension View {
    // List section spacing (iOS 17)
    func listSectionSpacing(_ spacing: CGFloat) -> some View {
        self
    }
}

// MARK: - Animation.spring(duration:bounce:) (iOS 17)

extension Animation {
    static func spring(
        duration: TimeInterval = 0.5,
        bounce: Double = 0
    ) -> Animation {
        let resolvedDuration = duration.isFinite && duration > 0
            ? duration
            : 0.5
        let resolvedBounce = bounce.isFinite
            ? min(max(bounce, -1), 1)
            : 0
        // Match LyricSpringSolver's duration/bounce conversion so the
        // animation and the analytic spring solvers agree.
        let omega = 2 * Double.pi / resolvedDuration
        return .interpolatingSpring(
            mass: 1,
            stiffness: omega * omega,
            damping: 2 * omega * (1 - resolvedBounce),
            initialVelocity: 0
        )
    }
}

// MARK: - Slider thumb / presentation adaptation (iOS 26 / 16.4)

struct IOS16PresentationAdaptation {
    static let automatic = IOS16PresentationAdaptation()
    static let none = IOS16PresentationAdaptation()
    static let sheet = IOS16PresentationAdaptation()
    static let popover = IOS16PresentationAdaptation()
    static let fullScreenCover = IOS16PresentationAdaptation()
}

extension View {
    /// iOS 26 slider-thumb hiding; on iOS 16 the thumb stays visible.
    func sliderThumbVisibility(_ visibility: Visibility) -> some View {
        self
    }

    /// iOS 16.4 compact presentation adaptation; no-op on iOS 16.0.
    func presentationCompactAdaptation(
        _ adaptation: IOS16PresentationAdaptation
    ) -> some View {
        self
    }
}

// MARK: - Spring solver (iOS 17 SwiftUI.Spring)

/// The analytic solver lives in MeloXShared as `LyricSpringSolver`;
/// expose it under SwiftUI's iOS 17 name for the remaining call sites,
/// plus the absolute from/to overloads SwiftUI provides.
typealias Spring = LyricSpringSolver

extension LyricSpringSolver {
    func value(
        fromValue: Double,
        toValue: Double,
        initialVelocity: Double,
        time: Double
    ) -> Double {
        fromValue + value(
            target: toValue - fromValue,
            initialVelocity: initialVelocity,
            time: time
        )
    }

    func velocity(
        fromValue: Double,
        toValue: Double,
        initialVelocity: Double,
        time: Double
    ) -> Double {
        velocity(
            target: toValue - fromValue,
            initialVelocity: initialVelocity,
            time: time
        )
    }

    func settlingDuration(
        fromValue: Double,
        toValue: Double,
        initialVelocity: Double,
        epsilon: Double = 0.001
    ) -> Double {
        settlingDuration(
            target: toValue - fromValue,
            initialVelocity: initialVelocity,
            epsilon: epsilon
        )
    }
}

// MARK: - Shape shorthand (iOS 17)

extension Shape where Self == Circle {
    static var circle: Circle { Circle() }
}

extension Shape where Self == Ellipse {
    static var ellipse: Ellipse { Ellipse() }
}

extension Shape where Self == Capsule {
    static var capsule: Capsule { Capsule() }
}

extension Shape where Self == Rectangle {
    static var rect: Rectangle { Rectangle() }
}

extension Shape where Self == RoundedRectangle {
    static func rect(
        cornerRadius: CGFloat,
        style: RoundedCornerStyle = .continuous
    ) -> RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: style)
    }

    static func rect(
        cornerSize: CGSize,
        style: RoundedCornerStyle = .continuous
    ) -> RoundedRectangle {
        RoundedRectangle(cornerSize: cornerSize, style: style)
    }
}

// MARK: - Round 2 shims

extension ToolbarContent {
    /// iOS 26 toolbar shared-background visibility; no-op on iOS 16.
    /// (The View shim above does not cover ToolbarContent call sites.)
    func sharedBackgroundVisibility(_ visibility: Visibility) -> some ToolbarContent {
        self
    }
}

// Liquid Glass effect (iOS 26) applied directly to views, e.g. the
// Tablet now-playing surfaces if they are compiled.
struct IOS16Glass {
    static var clear: IOS16Glass { IOS16Glass() }
    static var regular: IOS16Glass { IOS16Glass() }
    func interactive(_ isInteractive: Bool = true) -> IOS16Glass { self }
    func tint(_ color: Color?) -> IOS16Glass { self }
}

extension View {
    func glassEffect<S: Shape>(_ glass: IOS16Glass, in shape: S) -> some View {
        background(.ultraThinMaterial, in: shape)
    }

    func glassEffect(_ glass: IOS16Glass) -> some View {
        background(.ultraThinMaterial, in: Capsule())
    }
}

// Color.mix (iOS 18)
struct IOS16ColorMixSpace {
    static var perceptual: IOS16ColorMixSpace { IOS16ColorMixSpace() }
    static var device: IOS16ColorMixSpace { IOS16ColorMixSpace() }
}

extension Color {
    func mix(
        with color: Color,
        by fraction: Double,
        in colorSpace: IOS16ColorMixSpace
    ) -> Color {
        let clamped = min(max(fraction, 0), 1)
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        UIColor(self).getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        UIColor(color).getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let t = CGFloat(clamped)
        return Color(
            red: Double(r1 + (r2 - r1) * t),
            green: Double(g1 + (g2 - g1) * t),
            blue: Double(b1 + (b2 - b1) * t),
            opacity: Double(a1 + (a2 - a1) * t)
        )
    }
}

// navigationDestination(item:) (iOS 17)
extension View {
    func navigationDestination<Item: Identifiable, Destination: View>(
        item: Binding<Item?>,
        @ViewBuilder destination: @escaping (Item) -> Destination
    ) -> some View {
        background(
            NavigationLink(
                isActive: Binding(
                    get: { item.wrappedValue != nil },
                    set: { if !$0 { item.wrappedValue = nil } }
                )
            ) {
                if let value = item.wrappedValue {
                    destination(value)
                }
            } label: {
                EmptyView()
            }
            .hidden()
        )
    }
}

/// ContentUnavailableView with an already-localized String title
/// (the LocalizedStringKey init cannot take L10n.string results, and a
/// String overload would be ambiguous at string-literal call sites).
struct IOS16UnavailableView: View {
    private let title: String
    private let systemImage: String
    private let description: Text?

    init(_ title: String, systemImage: String, description: Text? = nil) {
        self.title = title
        self.systemImage = systemImage
        self.description = description
    }

    var body: some View {
        ContentUnavailableView(
            label: {
                SwiftUI.Label {
                    Text(verbatim: title)
                } icon: {
                    Image(systemName: systemImage)
                }
            },
            description: { description },
            actions: { EmptyView() }
        )
    }
}
