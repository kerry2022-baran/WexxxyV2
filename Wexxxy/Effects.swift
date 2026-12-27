import UIKit

/// Button that squeezes under the finger and springs back.
final class PressButton: UIButton {
    override var isHighlighted: Bool {
        didSet {
            guard oldValue != isHighlighted else { return }
            let down = isHighlighted
            Theme.spring(down ? 0.2 : 0.55) {
                self.transform = down ? CGAffineTransform(scaleX: 0.88, y: 0.88) : .identity
            }
        }
    }
}

/// Large text with a light sweeping across it.
final class ShimmerText: UIView {
    private let label: UILabel
    override class var layerClass: AnyClass { return CAGradientLayer.self }

    init(_ text: String) {
        let title = makeLabel(text, size: 36, weight: .heavy)
        title.textAlignment = .center
        label = title
        super.init(frame: .zero)
        let gradient = layer as? CAGradientLayer
        let soft = UIColor(white: 0.72, alpha: 1).cgColor
        gradient?.colors = [soft, UIColor.white.cgColor, soft]
        gradient?.startPoint = CGPoint(x: 0, y: 0.3)
        gradient?.endPoint = CGPoint(x: 1, y: 0.7)
        mask = label
    }

    required init?(coder: NSCoder) { fatalError("not supported") }

    override func layoutSubviews() {
        super.layoutSubviews()
        label.frame = bounds
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        let sweep = CABasicAnimation(keyPath: "locations")
        sweep.fromValue = [-1.0, -0.5, 0.0]
        sweep.toValue = [1.0, 1.5, 2.0]
        sweep.duration = 3.2
        sweep.repeatCount = .infinity
        sweep.isRemovedOnCompletion = false
        layer.add(sweep, forKey: "sweep")
    }
}
