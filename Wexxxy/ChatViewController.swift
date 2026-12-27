import UIKit

final class BubbleCell: UITableViewCell {
    private let bubble = UIView()
    private let label = makeLabel("", weight: .regular)
    private var leading: NSLayoutConstraint!
    private var trailing: NSLayoutConstraint!

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        selectionStyle = .none
        bubble.layer.cornerRadius = 18
        bubble.layer.borderWidth = 1
        bubble.layer.borderColor = UIColor(white: 1, alpha: 0.25).cgColor
        contentView.add(bubble)
        bubble.add(label)
        label.pin(to: bubble, inset: 12)
        leading = bubble.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 14)
        trailing = bubble.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -14)
        NSLayoutConstraint.activate([
            bubble.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 5),
            bubble.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -5),
            bubble.widthAnchor.constraint(lessThanOrEqualTo: contentView.widthAnchor, multiplier: 0.8)
        ])
        addGestureRecognizer(UILongPressGestureRecognizer(target: self, action: #selector(copyText(_:))))
    }

    required init?(coder: NSCoder) { fatalError("not supported") }

    func show(_ text: String, mine: Bool) {
        label.text = text
        leading.isActive = false
        trailing.isActive = false
        (mine ? trailing : leading)?.isActive = true
        bubble.backgroundColor = mine ? UIColor(white: 0.85, alpha: 0.9) : UIColor(white: 1, alpha: 0.14)
        label.textColor = mine ? .black : .white
    }

    @objc private func copyText(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began else { return }
        UIPasteboard.general.string = label.text
        Theme.bounce(bubble)
    }
}

final class ChatViewController: BaseViewController, UITableViewDataSource, UITextFieldDelegate {
    private var chat = ChatStore.shared.chats.first ?? Chat()
    private var pending = Set<String>()
    private let table = UITableView()
    private let inputCard = GlassView(radius: 28)
    private let field = makeField("message")
    private let micButton = makeButton(icon: "mic")
    private let sendButton = makeButton(icon: "send")
    private let titleButton = UIButton(type: .system)
    private let emptyLabel = makeLabel("", color: Theme.dim)
    private let speech = SpeechInput()
    private var inputBottom: NSLayoutConstraint!

    override func viewDidLoad() {
        super.viewDidLoad()
        titleButton.titleLabel?.font = Theme.font(17, .bold)
        titleButton.titleLabel?.lineBreakMode = .byTruncatingTail
        titleButton.tintColor = .white
        titleButton.frame = CGRect(x: 0, y: 0, width: 160, height: 40)
        titleButton.addTarget(self, action: #selector(rename), for: .touchUpInside)
        navigationItem.titleView = titleButton
        navigationItem.leftBarButtonItem = UIBarButtonItem(image: Theme.icon("chats"), style: .plain, target: self, action: #selector(openChats))
        navigationItem.rightBarButtonItems = [
            UIBarButtonItem(image: Theme.icon("general"), style: .plain, target: self, action: #selector(openSettings)),
            UIBarButtonItem(image: Theme.icon("plus"), style: .plain, target: self, action: #selector(newChat))
        ]

        table.backgroundColor = .clear
        table.separatorStyle = .none
        table.keyboardDismissMode = .onDrag
        table.dataSource = self
        table.rowHeight = UITableView.automaticDimension
        table.estimatedRowHeight = 60
        table.register(BubbleCell.self, forCellReuseIdentifier: "bubble")
        field.delegate = self
        micButton.addTarget(self, action: #selector(mic), for: .touchUpInside)
        sendButton.addTarget(self, action: #selector(send), for: .touchUpInside)
        emptyLabel.textAlignment = .center

        view.add(table, emptyLabel, inputCard)
        inputCard.content.add(micButton, field, sendButton)
        let safe = view.safeAreaLayoutGuide
        inputBottom = inputCard.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -8)
        NSLayoutConstraint.activate([
            table.topAnchor.constraint(equalTo: safe.topAnchor),
            table.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            table.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            table.bottomAnchor.constraint(equalTo: inputCard.topAnchor, constant: -8),
            emptyLabel.centerYAnchor.constraint(equalTo: table.centerYAnchor),
            emptyLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 40),
            emptyLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -40),
            inputCard.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 12),
            inputCard.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),
            inputCard.heightAnchor.constraint(equalToConstant: 56),
            inputBottom,
            micButton.leadingAnchor.constraint(equalTo: inputCard.content.leadingAnchor, constant: 6),
            micButton.centerYAnchor.constraint(equalTo: inputCard.content.centerYAnchor),
            field.leadingAnchor.constraint(equalTo: micButton.trailingAnchor, constant: 10),
            field.centerYAnchor.constraint(equalTo: inputCard.content.centerYAnchor),
            field.trailingAnchor.constraint(equalTo: sendButton.leadingAnchor, constant: -8),
            sendButton.trailingAnchor.constraint(equalTo: inputCard.content.trailingAnchor, constant: -6),
            sendButton.centerYAnchor.constraint(equalTo: inputCard.content.centerYAnchor)
        ])
        NotificationCenter.default.addObserver(self, selector: #selector(keyboard(_:)), name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if let saved = ChatStore.shared.chat(chat.id) {
            chat = saved
        } else if !chat.messages.isEmpty || chat.title != "new chat" {
            chat = Chat() // deleted from the list
        }
        refresh()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        speech.stop()
        view.endEditing(true)
    }

    private var rowCount: Int {
        return chat.messages.count + (pending.contains(chat.id) ? 1 : 0)
    }

    private func refresh() {
        titleButton.setTitle(chat.title.lowercased(), for: .normal)
        emptyLabel.text = Settings.model.isEmpty ? "tap the gear to connect your api." : "type a message or tap the mic."
        emptyLabel.isHidden = rowCount > 0
        table.reloadData()
        scrollToBottom()
    }

    private func scrollToBottom() {
        guard rowCount > 0 else { return }
        table.layoutIfNeeded()
        table.scrollToRow(at: IndexPath(row: rowCount - 1, section: 0), at: .bottom, animated: false)
    }

    private func popLast() {
        table.layoutIfNeeded()
        guard rowCount > 0, let cell = table.cellForRow(at: IndexPath(row: rowCount - 1, section: 0)) else { return }
        cell.transform = CGAffineTransform(translationX: 0, y: 30).scaledBy(x: 0.9, y: 0.9)
        Theme.spring { cell.transform = .identity }
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return rowCount
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "bubble", for: indexPath) as! BubbleCell
        if indexPath.row < chat.messages.count {
            let m = chat.messages[indexPath.row]
            cell.show(m.text, mine: m.role == "user")
        } else {
            cell.show("thinking…", mine: false)
        }
        return cell
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        send()
        return false
    }

    @objc private func send() {
        let text = (field.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !pending.contains(chat.id) else { return }
        speech.stop()
        Theme.bounce(sendButton)
        field.text = ""
        if chat.messages.isEmpty && chat.title == "new chat" { chat.title = String(text.prefix(32)) }
        chat.messages.append(Message(role: "user", text: text))
        chat.updated = Date()
        ChatStore.shared.upsert(chat)
        requestReply(for: chat.id)
    }

    private func requestReply(for id: String) {
        guard !pending.contains(id), let target = ChatStore.shared.chat(id) else { return }
        pending.insert(id)
        refresh()
        popLast()
        ChatAPI.send(target.messages) { [weak self] result in
            guard let self = self else { return }
            self.pending.remove(id)
            guard var saved = ChatStore.shared.chat(id) else { return }
            switch result {
            case .success(let reply):
                saved.messages.append(Message(role: "assistant", text: reply))
                saved.updated = Date()
                ChatStore.shared.upsert(saved)
                if self.chat.id == id {
                    self.chat = saved
                    self.refresh()
                    self.popLast()
                }
            case .failure(let error):
                if self.chat.id == id { self.refresh() }
                (self.navigationController?.topViewController ?? self).showCard(error.localizedDescription.lowercased(), actions: [
                    CardAction("retry") { [weak self] _ in self?.requestReply(for: id) },
                    CardAction("close")
                ])
            }
        }
    }

    @objc private func mic() {
        speech.toggle(from: self, button: micButton, field: field) {}
    }

    private func switchTo(_ new: Chat) {
        speech.stop()
        chat = new
        field.text = ""
        refresh()
        table.transform = CGAffineTransform(translationX: 60, y: 0)
        table.alpha = 0
        Theme.spring {
            self.table.transform = .identity
            self.table.alpha = 1
        }
    }

    @objc private func newChat() { switchTo(Chat()) }

    @objc private func rename() {
        showCard("rename chat", text: chat.title, actions: [
            CardAction("save") { [weak self] name in
                guard let self = self else { return }
                let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !clean.isEmpty else { return }
                self.chat.title = clean
                ChatStore.shared.upsert(self.chat)
                self.refresh()
            },
            CardAction("cancel")
        ])
    }

    @objc private func openChats() {
        let list = ChatsViewController()
        list.onSelect = { [weak self] selected in self?.switchTo(selected) }
        navigationController?.pushViewController(list, animated: true)
    }

    @objc private func openSettings() {
        navigationController?.pushViewController(SettingsViewController(), animated: true)
    }

    @objc private func keyboard(_ note: Notification) {
        guard let frame = (note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue else { return }
        let overlap = max(0, view.bounds.maxY - view.convert(frame, from: nil).minY)
        inputBottom.constant = -(max(0, overlap - view.safeAreaInsets.bottom) + 8)
        Theme.spring {
            self.view.layoutIfNeeded()
        }
        scrollToBottom()
    }
}
