import UIKit

extension UIView {
    func add(_ views: UIView...) {
        for v in views {
            v.translatesAutoresizingMaskIntoConstraints = false
            addSubview(v)
        }
    }

    func pin(to other: UIView, inset: CGFloat = 0) {
        NSLayoutConstraint.activate([
            topAnchor.constraint(equalTo: other.topAnchor, constant: inset),
            bottomAnchor.constraint(equalTo: other.bottomAnchor, constant: -inset),
            leadingAnchor.constraint(equalTo: other.leadingAnchor, constant: inset),
            trailingAnchor.constraint(equalTo: other.trailingAnchor, constant: -inset)
        ])
    }
}

/// Liquid glass: deep blur, a faint tint and a light-catching rim.
final class GlassView: UIView {
    let blur = UIVisualEffectView(effect: UIBlurEffect(style: .dark))
    var content: UIView { return blur.contentView }
    private let radius: CGFloat
    private let rim = CAGradientLayer()
    private let rimShape = CAShapeLayer()

    init(radius: CGFloat = 30) {
        self.radius = radius
        super.init(frame: .zero)
        blur.layer.cornerRadius = radius
        blur.clipsToBounds = true
        blur.contentView.backgroundColor = UIColor(white: 1, alpha: 0.07)
        add(blur)
        blur.pin(to: self)
        rim.colors = [0.65, 0.08, 0.04, 0.35].map { UIColor(white: 1, alpha: CGFloat($0)).cgColor }
        rim.locations = [0, 0.35, 0.65, 1]
        rim.startPoint = CGPoint(x: 0, y: 0)
        rim.endPoint = CGPoint(x: 1, y: 1)
        rimShape.fillColor = nil
        rimShape.strokeColor = UIColor.black.cgColor
        rimShape.lineWidth = 1
        rim.mask = rimShape
        layer.addSublayer(rim)
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.5
        layer.shadowRadius = 20
        layer.shadowOffset = CGSize(width: 0, height: 10)
    }

    required init?(coder: NSCoder) { fatalError("not supported") }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: radius).cgPath
        rim.frame = bounds
        rimShape.path = UIBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), cornerRadius: radius).cgPath
    }
}

/// Black canvas with slowly drifting light for the glass to refract.
final class BackdropView: UIView {
    private let glows = [CAGradientLayer(), CAGradientLayer(), CAGradientLayer()]
    private var size = CGSize.zero

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .black
        clipsToBounds = true
        for (i, glow) in glows.enumerated() {
            let alpha: CGFloat = [0.34, 0.22, 0.16][i]
            glow.type = .radial
            glow.colors = [UIColor(white: 1, alpha: alpha).cgColor, UIColor(white: 1, alpha: 0).cgColor]
            glow.startPoint = CGPoint(x: 0.5, y: 0.5)
            glow.endPoint = CGPoint(x: 1, y: 1)
            layer.addSublayer(glow)
        }
    }

    required init?(coder: NSCoder) { fatalError("not supported") }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard size != bounds.size else { return }
        size = bounds.size
        let w = size.width, h = size.height
        let path: [(CGPoint, CGPoint, CGFloat)] = [
            (CGPoint(x: 0, y: h * 0.1), CGPoint(x: w * 0.8, y: h * 0.3), w * 1.3),
            (CGPoint(x: w, y: h * 0.65), CGPoint(x: w * 0.3, y: h * 0.5), w * 1.5),
            (CGPoint(x: w * 0.2, y: h), CGPoint(x: w * 0.9, y: h * 0.9), w)
        ]
        for (i, (glow, p)) in zip(glows, path).enumerated() {
            glow.bounds = CGRect(x: 0, y: 0, width: p.2, height: p.2)
            glow.position = p.0
            glow.removeAllAnimations()
            if UIAccessibility.isReduceMotionEnabled { continue }
            let drift = CABasicAnimation(keyPath: "position")
            drift.fromValue = NSValue(cgPoint: p.0)
            drift.toValue = NSValue(cgPoint: p.1)
            drift.duration = 9 + Double(i) * 3
            drift.autoreverses = true
            drift.repeatCount = .infinity
            drift.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            drift.isRemovedOnCompletion = false
            glow.add(drift, forKey: "drift")
        }
    }
}

class BaseViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        let backdrop = BackdropView()
        view.add(backdrop)
        backdrop.pin(to: view)
        navigationItem.backBarButtonItem = UIBarButtonItem(title: "back", style: .plain, target: nil, action: nil)
    }
}

func makeButton(title: String? = nil, icon: String? = nil, size: CGFloat = 44) -> UIButton {
    let b = PressButton(type: .system)
    if let title = title {
        b.setTitle(title, for: .normal)
        b.titleLabel?.font = Theme.font(16, .bold)
    }
    if let icon = icon {
        b.setImage(Theme.icon(icon), for: .normal)
        b.accessibilityLabel = icon
    }
    b.tintColor = .white
    b.backgroundColor = Theme.fill
    b.layer.cornerRadius = size / 2
    b.translatesAutoresizingMaskIntoConstraints = false
    b.heightAnchor.constraint(equalToConstant: size).isActive = true
    if title == nil { b.widthAnchor.constraint(equalToConstant: size).isActive = true }
    return b
}

func makeField(_ placeholder: String) -> UITextField {
    let f = UITextField()
    f.attributedPlaceholder = NSAttributedString(string: placeholder, attributes: [.foregroundColor: Theme.dim])
    f.textColor = .white
    f.font = Theme.font(16, .medium)
    f.keyboardAppearance = .dark
    f.translatesAutoresizingMaskIntoConstraints = false
    f.heightAnchor.constraint(equalToConstant: 44).isActive = true
    return f
}

func makeLabel(_ text: String, size: CGFloat = 16, weight: UIFont.Weight = .semibold, color: UIColor = .white) -> UILabel {
    let l = UILabel()
    l.text = text
    l.font = Theme.font(size, weight)
    l.textColor = color
    l.numberOfLines = 0
    return l
}
