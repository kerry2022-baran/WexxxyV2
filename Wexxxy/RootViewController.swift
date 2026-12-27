import UIKit

/// Chat card over a side menu; drag right to reveal the chats.
final class RootViewController: UIViewController, UIGestureRecognizerDelegate {
    private let menu = ChatsViewController()
    private let chat = ChatViewController()
    private lazy var content: UINavigationController = UINavigationController(rootViewController: self.chat)
    private let shade = UIButton()
    private var isOpen = false
    private var menuWidth: CGFloat { return view.bounds.width * 0.82 }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        addChild(menu)
        view.add(menu.view)
        menu.didMove(toParent: self)
        addChild(content)
        view.add(content.view)
        content.view.pin(to: view)
        content.didMove(toParent: self)
        content.view.clipsToBounds = true
        content.view.layer.borderColor = UIColor(white: 1, alpha: 0.22).cgColor
        content.view.add(shade)
        shade.pin(to: content.view)
        shade.isHidden = true
        shade.addTarget(self, action: #selector(closeMenu), for: .touchUpInside)
        NSLayoutConstraint.activate([
            menu.view.topAnchor.constraint(equalTo: view.topAnchor),
            menu.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            menu.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            menu.view.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.84)
        ])
        let pan = UIPanGestureRecognizer(target: self, action: #selector(panned(_:)))
        pan.delegate = self
        view.addGestureRecognizer(pan)

        chat.onMenu = { [weak self] in self?.openMenu() }
        menu.onSelect = { [weak self] selected in
            self?.chat.switchTo(selected)
            self?.closeMenu()
        }
        menu.onNew = { [weak self] in
            self?.chat.switchTo(Chat())
            self?.closeMenu()
        }
        menu.onSettings = { [weak self] in
            self?.closeMenu()
            self?.content.pushViewController(ConfigViewController(), animated: true)
        }
        apply(0)
    }

    private func apply(_ p: CGFloat) {
        let scale = 1 - 0.1 * p
        content.view.transform = CGAffineTransform(translationX: menuWidth * p, y: 0).scaledBy(x: scale, y: scale)
        content.view.layer.cornerRadius = 40 * p
        content.view.layer.borderWidth = p
        shade.backgroundColor = UIColor(white: 0, alpha: 0.35 * p)
        menu.view.alpha = p
        menu.view.transform = CGAffineTransform(translationX: -50 * (1 - p), y: 0)
    }

    private func prepare() {
        view.endEditing(true)
        chat.stopSpeech()
        menu.reload()
        shade.isHidden = false
        content.view.bringSubviewToFront(shade)
    }

    private func openMenu() {
        prepare()
        isOpen = true
        Theme.spring(0.6, { self.apply(1) })
        menu.reveal()
    }

    @objc private func closeMenu() {
        isOpen = false
        view.endEditing(true)
        menu.stopSpeech()
        chat.sync()
        Theme.spring(0.55, { self.apply(0) }, completion: { _ in
            if !self.isOpen { self.shade.isHidden = true }
        })
    }

    @objc private func panned(_ pan: UIPanGestureRecognizer) {
        let start: CGFloat = isOpen ? 1 : 0
        let p = min(1, max(0, start + pan.translation(in: view).x / menuWidth))
        switch pan.state {
        case .began: prepare()
        case .changed: apply(p)
        case .ended, .cancelled, .failed:
            if p + pan.velocity(in: view).x / 1500 > 0.5 {
                isOpen = true
                Theme.spring(0.5, { self.apply(1) })
            } else {
                closeMenu()
            }
        default: break
        }
    }

    func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool {
        guard let pan = gesture as? UIPanGestureRecognizer, presentedViewController == nil else { return false }
        let v = pan.velocity(in: view)
        guard abs(v.x) > abs(v.y) else { return false }
        // Closing only from the chat edge keeps row swipe actions working.
        if isOpen { return v.x < 0 && pan.location(in: view).x > menuWidth }
        return v.x > 0 && content.viewControllers.count == 1
    }

    func gestureRecognizer(_ gesture: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
        guard let scroll = other.view as? UIScrollView else { return false }
        return other === scroll.panGestureRecognizer && scroll.isDescendant(of: content.view)
    }
}
