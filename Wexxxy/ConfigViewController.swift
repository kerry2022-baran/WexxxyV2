import UIKit

final class ConfigViewController: BaseViewController {
    private let scroll = UIScrollView()
    private let urlField = makeField("https://api.openai.com/v1")
    private let keyField = makeField("api key")
    private let modelField = makeField("model name")
    private let persona = UITextView()

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "ai configuration"
        urlField.text = Settings.baseURL
        urlField.keyboardType = .URL
        keyField.text = Settings.apiKey
        keyField.isSecureTextEntry = true
        modelField.text = Settings.model
        for f in [urlField, keyField, modelField] {
            f.autocapitalizationType = .none
            f.autocorrectionType = .no
            f.addTarget(self, action: #selector(done), for: .editingDidEndOnExit)
        }
        persona.text = Settings.persona
        persona.font = Theme.font(16, .regular)
        persona.textColor = .white
        persona.backgroundColor = Theme.fill
        persona.layer.cornerRadius = 14
        persona.keyboardAppearance = .dark
        persona.heightAnchor.constraint(equalToConstant: 150).isActive = true

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 8
        let rows: [(String, UIView)] = [("api base url", urlField), ("api key", keyField), ("model name", modelField), ("bot persona / system prompt", persona)]
        for (name, input) in rows {
            stack.addArrangedSubview(makeLabel(name, size: 13, color: Theme.silver))
            stack.addArrangedSubview(input)
        }
        let save = makeButton(title: "save", size: 50)
        save.backgroundColor = .white
        save.tintColor = .black
        save.addTarget(self, action: #selector(saveTapped), for: .touchUpInside)
        stack.addArrangedSubview(save)

        let card = GlassView()
        view.add(scroll)
        scroll.pin(to: view)
        scroll.keyboardDismissMode = .interactive
        scroll.add(card)
        card.content.add(stack)
        stack.pin(to: card.content, inset: 18)
        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: scroll.topAnchor, constant: 10),
            card.bottomAnchor.constraint(equalTo: scroll.bottomAnchor, constant: -20),
            card.leadingAnchor.constraint(equalTo: scroll.leadingAnchor, constant: 16),
            card.widthAnchor.constraint(equalTo: scroll.widthAnchor, constant: -32)
        ])
        NotificationCenter.default.addObserver(self, selector: #selector(keyboard(_:)), name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
    }

    @objc private func keyboard(_ note: Notification) {
        guard let frame = (note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue else { return }
        let overlap = max(0, view.bounds.maxY - view.convert(frame, from: nil).minY)
        scroll.contentInset.bottom = overlap
        scroll.scrollIndicatorInsets.bottom = overlap
    }

    @objc private func done() { view.endEditing(true) }

    @objc private func saveTapped() {
        let url = (urlField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard ChatAPI.endpoint(url) != nil else {
            return showCard("enter a full url that starts with https:// or http://")
        }
        Settings.baseURL = url
        Settings.apiKey = (keyField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        Settings.model = (modelField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        Settings.persona = persona.text ?? ""
        showCard("saved", actions: [CardAction("ok") { [weak self] _ in
            self?.navigationController?.popViewController(animated: true)
        }])
    }
}
