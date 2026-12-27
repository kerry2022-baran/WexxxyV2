import UIKit

struct CardAction {
    let title: String
    let handler: ((String) -> Void)?
    init(_ title: String, _ handler: ((String) -> Void)? = nil) {
        self.title = title
        self.handler = handler
    }
}

/// Floating frosted dialog with spring and blur transitions.
final class CardViewController: UIViewController {
    private let dimmer = UIVisualEffectView(effect: nil)
    private let card = GlassView(radius: 36)
    private let message: String
    private let iconName: String?
    private let actions: [CardAction]
    private var field: UITextField?

    init(message: String, icon: String? = nil, text: String? = nil, actions: [CardAction]) {
        self.message = message
        self.iconName = icon
        self.actions = actions
        super.init(nibName: nil, bundle: nil)
        if let text = text {
            let f = makeField("name")
            f.text = text
            f.textAlignment = .center
            f.backgroundColor = Theme.fill
            f.layer.cornerRadius = 12
            f.clearButtonMode = .whileEditing
            field = f
        }
        modalPresentationStyle = .overFullScreen
    }

    required init?(coder: NSCoder) { fatalError("not supported") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.add(dimmer, card)
        dimmer.pin(to: view)

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 14
        if let name = iconName {
            let image = UIImageView(image: Theme.icon(name))
            image.tintColor = .white
            image.contentMode = .center
            stack.addArrangedSubview(image)
        }
        let label = makeLabel(message, size: 17, weight: .bold)
        label.textAlignment = .center
        stack.addArrangedSubview(label)
        if let field = field { stack.addArrangedSubview(field) }
        for (i, action) in actions.enumerated() {
            let b = makeButton(title: action.title)
            b.tag = i
            if i == 0 {
                b.backgroundColor = .white
                b.tintColor = .black
            }
            b.addTarget(self, action: #selector(tapped(_:)), for: .touchUpInside)
            stack.addArrangedSubview(b)
        }
        card.content.add(stack)
        stack.pin(to: card.content, inset: 20)
        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            card.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: field == nil ? 0 : -90),
            card.widthAnchor.constraint(equalToConstant: 280)
        ])
        card.alpha = 0
        card.transform = CGAffineTransform(scaleX: 0.7, y: 0.7)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        Theme.spring(0.55, {
            self.dimmer.effect = UIBlurEffect(style: .dark)
            self.card.alpha = 1
            self.card.transform = .identity
        })
        field?.becomeFirstResponder()
    }

    @objc private func tapped(_ sender: UIButton) {
        let action = actions[sender.tag]
        let text = field?.text ?? ""
        view.endEditing(true)
        view.isUserInteractionEnabled = false
        Theme.spring(0.35, {
            self.dimmer.effect = nil
            self.card.alpha = 0
            self.card.transform = CGAffineTransform(scaleX: 0.8, y: 0.8)
        }, completion: { _ in
            self.dismiss(animated: false) { action.handler?(text) }
        })
    }
}

extension UIViewController {
    func showCard(_ message: String, icon: String? = nil, text: String? = nil, actions: [CardAction] = [CardAction("ok")]) {
        guard presentedViewController == nil else { return }
        view.endEditing(true)
        present(CardViewController(message: message, icon: icon, text: text, actions: actions), animated: false)
    }
}
