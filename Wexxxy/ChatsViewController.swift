import UIKit

final class ChatsViewController: BaseViewController, UITableViewDataSource, UITableViewDelegate {
    var onSelect: ((Chat) -> Void)?
    private let searchCard = GlassView(radius: 24)
    private let field = makeField("search chats")
    private let micButton = makeButton(icon: "mic", size: 36)
    private let table = UITableView()
    private let speech = SpeechInput()
    private var results: [(chat: Chat, preview: String)] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "chats"
        field.clearButtonMode = .whileEditing
        field.autocapitalizationType = .none
        field.addTarget(self, action: #selector(reload), for: .editingChanged)
        field.addTarget(self, action: #selector(done), for: .editingDidEndOnExit)
        micButton.addTarget(self, action: #selector(mic), for: .touchUpInside)
        table.backgroundColor = .clear
        table.separatorColor = Theme.fill
        table.tableFooterView = UIView()
        table.keyboardDismissMode = .onDrag
        table.dataSource = self
        table.delegate = self
        table.rowHeight = 64

        view.add(searchCard, table)
        searchCard.content.add(micButton, field)
        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            searchCard.topAnchor.constraint(equalTo: safe.topAnchor, constant: 8),
            searchCard.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 14),
            searchCard.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -14),
            searchCard.heightAnchor.constraint(equalToConstant: 48),
            micButton.leadingAnchor.constraint(equalTo: searchCard.content.leadingAnchor, constant: 6),
            micButton.centerYAnchor.constraint(equalTo: searchCard.content.centerYAnchor),
            field.leadingAnchor.constraint(equalTo: micButton.trailingAnchor, constant: 10),
            field.trailingAnchor.constraint(equalTo: searchCard.content.trailingAnchor, constant: -12),
            field.centerYAnchor.constraint(equalTo: searchCard.content.centerYAnchor),
            table.topAnchor.constraint(equalTo: searchCard.bottomAnchor, constant: 8),
            table.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            table.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            table.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        reload()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        Theme.bounce(searchCard)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        speech.stop()
    }

    @objc private func reload() {
        results = ChatStore.shared.search(field.text ?? "")
        table.reloadData()
    }

    @objc private func done() { field.resignFirstResponder() }

    @objc private func mic() {
        speech.toggle(from: self, button: micButton, field: field) { [weak self] in
            // Dictation adds a full stop that would break matching.
            if let text = self?.field.text, text.hasSuffix(".") { self?.field.text = String(text.dropLast()) }
            self?.reload()
        }
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return results.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        cell.backgroundColor = .clear
        cell.textLabel?.text = results[indexPath.row].chat.title.lowercased()
        cell.textLabel?.textColor = .white
        cell.textLabel?.font = Theme.font(17, .bold)
        cell.detailTextLabel?.text = results[indexPath.row].preview
        cell.detailTextLabel?.textColor = Theme.dim
        cell.detailTextLabel?.font = Theme.font(14, .regular)
        let selected = UIView()
        selected.backgroundColor = Theme.fill
        cell.selectedBackgroundView = selected
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        onSelect?(results[indexPath.row].chat)
        navigationController?.popViewController(animated: true)
    }

    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        let chat = results[indexPath.row].chat
        let delete = UIContextualAction(style: .normal, title: "delete") { [weak self] _, _, done in
            done(true)
            self?.showCard("delete this chat?", actions: [
                CardAction("delete") { _ in
                    ChatStore.shared.delete(chat.id)
                    self?.reload()
                },
                CardAction("cancel")
            ])
        }
        delete.backgroundColor = UIColor(white: 0.25, alpha: 1)
        let rename = UIContextualAction(style: .normal, title: "rename") { [weak self] _, _, done in
            done(true)
            self?.showCard("rename chat", text: chat.title, actions: [
                CardAction("save") { name in
                    let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !clean.isEmpty, var saved = ChatStore.shared.chat(chat.id) else { return }
                    saved.title = clean
                    ChatStore.shared.upsert(saved)
                    self?.reload()
                },
                CardAction("cancel")
            ])
        }
        rename.backgroundColor = Theme.grey
        let config = UISwipeActionsConfiguration(actions: [delete, rename])
        config.performsFirstActionWithFullSwipe = false
        return config
    }
}
