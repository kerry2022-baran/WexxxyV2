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

/// Frosted plastic card: blur, white hairline border, soft shadow.
final class GlassView: UIView {
    let blur: UIVisualEffectView
    var content: UIView { return blur.contentView }
    private let radius: CGFloat

    init(radius: CGFloat = 22, style: UIBlurEffect.Style = .light) {
        self.radius = radius
        blur = UIVisualEffectView(effect: UIBlurEffect(style: style))
        super.init(frame: .zero)
        blur.layer.cornerRadius = radius
        blur.layer.borderWidth = 1
        blur.layer.borderColor = UIColor(white: 1, alpha: 0.35).cgColor
        blur.clipsToBounds = true
        blur.contentView.backgroundColor = UIColor(white: 0.15, alpha: 0.35)
        add(blur)
        blur.pin(to: self)
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.35
        layer.shadowRadius = 14
        layer.shadowOffset = CGSize(width: 0, height: 8)
    }

    required init?(coder: NSCoder) { fatalError("not supported") }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: radius).cgPath
    }
}

/// Grey gradient with soft shapes so the blur has something to frost.
final class BackdropView: UIView {
    override class var layerClass: AnyClass { return CAGradientLayer.self }
    private let orbs = [UIView(), UIView(), UIView()]

    override init(frame: CGRect) {
        super.init(frame: frame)
        (layer as? CAGradientLayer)?.colors = [UIColor(white: 0.22, alpha: 1).cgColor, UIColor.black.cgColor]
        for (i, orb) in orbs.enumerated() {
            orb.backgroundColor = UIColor(white: [0.6, 0.38, 0.8][i], alpha: [0.45, 0.6, 0.18][i])
            addSubview(orb)
        }
    }

    required init?(coder: NSCoder) { fatalError("not supported") }

    override func layoutSubviews() {
        super.layoutSubviews()
        let w = bounds.width, h = bounds.height
        let frames = [CGRect(x: -w * 0.25, y: h * 0.12, width: w * 0.7, height: w * 0.7),
                      CGRect(x: w * 0.55, y: h * 0.42, width: w * 0.75, height: w * 0.75),
                      CGRect(x: w * 0.05, y: h * 0.76, width: w * 0.5, height: w * 0.5)]
        for (orb, frame) in zip(orbs, frames) {
            orb.frame = frame
            orb.layer.cornerRadius = frame.width / 2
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
    let b = UIButton(type: .system)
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
