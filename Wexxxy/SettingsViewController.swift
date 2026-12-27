import UIKit

/// The system toggles are a visual control panel; iOS does not let apps change radios.
final class SettingsViewController: BaseViewController {
    private let items = [("airplane mode", "plane"), ("wi-fi", "wifi"), ("bluetooth", "bluetooth"), ("vpn", "vpn"), ("general", "general")]
    private let card = GlassView()
    private var switches: [String: UISwitch] = [:]
    private var circles: [String: UIButton] = [:]

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "settings"

        let rows = UIStackView()
        rows.axis = .vertical
        rows.spacing = 8
        for (name, key) in items {
            let icon = UIImageView(image: Theme.icon(key))
            icon.tintColor = .white
            icon.contentMode = .center
            icon.widthAnchor.constraint(equalToConstant: 28).isActive = true
            let toggle = UISwitch()
            toggle.onTintColor = Theme.silver
            toggle.thumbTintColor = .white
            toggle.backgroundColor = UIColor(white: 0.3, alpha: 1)
            toggle.layer.cornerRadius = 15.5
            toggle.isOn = Settings.toggle(key)
            toggle.accessibilityLabel = name
            toggle.accessibilityIdentifier = key
            toggle.addTarget(self, action: #selector(flipped(_:)), for: .valueChanged)
            switches[key] = toggle
            let row = UIStackView(arrangedSubviews: [icon, makeLabel(name), toggle])
            row.spacing = 12
            row.alignment = .center
            row.heightAnchor.constraint(equalToConstant: 40).isActive = true
            rows.addArrangedSubview(row)
        }
        let ai = makeButton(title: "ai configuration")
        ai.addTarget(self, action: #selector(openConfig), for: .touchUpInside)
        rows.addArrangedSubview(ai)

        let corner = UIStackView()
        corner.spacing = 12
        for key in ["wifi", "bluetooth", "plane", "accessibility"] {
            let b = makeButton(icon: key, size: 52)
            b.accessibilityIdentifier = key
            b.addTarget(self, action: #selector(circleTapped(_:)), for: .touchUpInside)
            circles[key] = b
            corner.addArrangedSubview(b)
        }

        view.add(card, corner)
        card.content.add(rows)
        rows.pin(to: card.content, inset: 18)
        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: safe.topAnchor, constant: 10),
            card.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 18),
            card.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -18),
            corner.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -18),
            corner.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -18)
        ])
        circles.keys.forEach { paint($0) }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        card.transform = CGAffineTransform(translationX: 0, y: 60)
        Theme.spring(0.6, { self.card.transform = .identity })
    }

    private func apply(_ key: String, _ on: Bool) {
        Settings.setToggle(key, on)
        switches[key]?.setOn(on, animated: true)
        if let toggle = switches[key] { Theme.bounce(toggle) }
        paint(key)
    }

    private func paint(_ key: String) {
        guard let button = circles[key] else { return }
        let on = Settings.toggle(key)
        Theme.spring {
            button.backgroundColor = on ? UIColor(white: 0.92, alpha: 1) : Theme.fill
            button.tintColor = on ? .black : .white
        }
        button.accessibilityValue = on ? "on" : "off"
    }

    @objc private func flipped(_ sender: UISwitch) {
        if let key = sender.accessibilityIdentifier { apply(key, sender.isOn) }
    }

    @objc private func circleTapped(_ sender: UIButton) {
        guard let key = sender.accessibilityIdentifier else { return }
        apply(key, !Settings.toggle(key))
        Theme.bounce(sender)
    }

    @objc private func openConfig() {
        navigationController?.pushViewController(ConfigViewController(), animated: true)
    }
}
