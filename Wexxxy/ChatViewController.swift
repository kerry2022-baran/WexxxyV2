import UIKit

final class BubbleCell: UITableViewCell {
    private let bubble = UIView()
    private let label = makeLabel("", weight: .regular)
    private let dots = CAReplicatorLayer()
    private let dot = CALayer()
    private var leading: NSLayoutConstraint!
    private var trailing: NSLayoutConstraint!

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        selectionStyle = .none
        bubble.layer.cornerRadius = 22
        bubble.layer.borderWidth = 1
        bubble.layer.borderColor = UIColor(white: 1, alpha: 0.25).cgColor
        contentView.add(bubble)
        dot.frame = CGRect(x: 16, y: 18, width: 7, height: 7)
        dot.cornerRadius = 3.5
        dot.backgroundColor = UIColor.white.cgColor
        dots.addSublayer(dot)
        dots.instanceCount = 3
        dots.instanceDelay = 0.18
        dots.instanceTransform = CATransform3DMakeTranslation(13, 0, 0)
        bubble.layer.addSublayer(dots)
        bubble.add(label)
        label.pin(to: bubble, inset: 13)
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

    func show(_ text: String, mine: Bool, typing: Bool = false) {
        label.text = typing ? "           " : text
        dots.isHidden = !typing
        if typing {
            let pulse = CABasicAnimation(keyPath: "opacity")
            pulse.fromValue = 1
            pulse.toValue = 0.15
            pulse.duration = 0.55
            pulse.autoreverses = true
            pulse.repeatCount = .infinity
            dot.add(pulse, forKey: "pulse")
        }
        leading.isActive = false
        trailing.isActive = false
        (mine ? trailing : leading)?.isActive = true
        bubble.backgroundColor = mine ? .white : UIColor(white: 1, alpha: 0.1)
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
    var onMenu: (() -> Void)?
    private let tableBox = UIView()
    private let fade = CAGradientLayer()
    private let inputCard = GlassView(radius: 30)
    private let field = makeField("message")
    private let micButton = makeButton(icon: "mic")
    private let sendButton = makeButton(icon: "send")
    private let titleButton = PressButton(type: .system)
    private let hello = makeLabel("", size: 17, color: Theme.dim)
    private let headline = ShimmerText("what’s on\nyour mind?")
    private let hint = makeLabel("", size: 14, weight: .medium, color: Theme.dim)
    private let greeting = UIStackView()
    private let speech = SpeechInput()
    private var inputBottom: NSLayoutConstraint!

    override func viewDidLoad() {
        super.viewDidLoad()
        let menuGlass = circle("chats", #selector(openMenu))
        let newGlass = circle("plus", #selector(newChat))
        let titleGlass = GlassView(radius: 24)
        titleButton.titleLabel?.font = Theme.font(16, .bold)
        titleButton.titleLabel?.lineBreakMode = .byTruncatingTail
        titleButton.tintColor = .white
        titleButton.contentEdgeInsets = UIEdgeInsets(top: 0, left: 18, bottom: 0, right: 18)
        titleButton.addTarget(self, action: #selector(rename), for: .touchUpInside)
        titleGlass.content.add(titleButton)
        titleButton.pin(to: titleGlass.content)

        table.backgroundColor = .clear
        table.separatorStyle = .none
        table.keyboardDismissMode = .onDrag
        table.contentInsetAdjustmentBehavior = .never
        table.showsVerticalScrollIndicator = false
        table.dataSource = self
        table.rowHeight = UITableView.automaticDimension
        table.estimatedRowHeight = 60
        table.register(BubbleCell.self, forCellReuseIdentifier: "bubble")
        fade.colors = [UIColor.clear.cgColor, UIColor.black.cgColor, UIColor.black.cgColor, UIColor.clear.cgColor]
        tableBox.layer.mask = fade

        field.delegate = self
        field.addTarget(self, action: #selector(textChanged), for: .editingChanged)
        micButton.addTarget(self, action: #selector(mic), for: .touchUpInside)
        sendButton.addTarget(self, action: #selector(send), for: .touchUpInside)
        sendButton.backgroundColor = .white
        sendButton.tintColor = .black

        greeting.axis = .vertical
        greeting.spacing = 12
        hello.textAlignment = .center
        hint.textAlignment = .center
        headline.heightAnchor.constraint(equalToConstant: 96).isActive = true
        [hello, headline, hint].forEach { greeting.addArrangedSubview($0) }

        view.add(tableBox, greeting, menuGlass, titleGlass, newGlass, inputCard)
        tableBox.add(table)
        table.pin(to: tableBox)
        inputCard.content.add(micButton, field, sendButton)
        let safe = view.safeAreaLayoutGuide
        inputBottom = inputCard.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -10)
        NSLayoutConstraint.activate([
            menuGlass.topAnchor.constraint(equalTo: safe.topAnchor, constant: 8),
            menuGlass.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 14),
            newGlass.topAnchor.constraint(equalTo: menuGlass.topAnchor),
            newGlass.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -14),
            titleGlass.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            titleGlass.topAnchor.constraint(equalTo: menuGlass.topAnchor),
            titleGlass.heightAnchor.constraint(equalToConstant: 48),
            titleGlass.widthAnchor.constraint(lessThanOrEqualTo: view.widthAnchor, constant: -160),
            tableBox.topAnchor.constraint(equalTo: view.topAnchor),
            tableBox.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableBox.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableBox.bottomAnchor.constraint(equalTo: inputCard.topAnchor, constant: -6),
            greeting.centerYAnchor.constraint(equalTo: tableBox.centerYAnchor, constant: 20),
            greeting.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 28),
            greeting.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -28),
            inputCard.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 14),
            inputCard.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -14),
            inputCard.heightAnchor.constraint(equalToConstant: 60),
            inputBottom,
            micButton.leadingAnchor.constraint(equalTo: inputCard.content.leadingAnchor, constant: 8),
            micButton.centerYAnchor.constraint(equalTo: inputCard.content.centerYAnchor),
            field.leadingAnchor.constraint(equalTo: micButton.trailingAnchor, constant: 12),
            field.centerYAnchor.constraint(equalTo: inputCard.content.centerYAnchor),
            field.trailingAnchor.constraint(equalTo: sendButton.leadingAnchor, constant: -8),
            sendButton.trailingAnchor.constraint(equalTo: inputCard.content.trailingAnchor, constant: -8),
            sendButton.centerYAnchor.constraint(equalTo: inputCard.content.centerYAnchor)
        ])
        NotificationCenter.default.addObserver(self, selector: #selector(keyboard(_:)), name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
        textChanged()
    }

    private func circle(_ icon: String, _ action: Selector) -> GlassView {
        let glass = GlassView(radius: 24)
        let button = makeButton(icon: icon, size: 48)
        button.backgroundColor = .clear
        button.addTarget(self, action: action, for: .touchUpInside)
        glass.content.add(button)
        button.pin(to: glass.content)
        return glass
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let top = view.safeAreaInsets.top
        table.contentInset = UIEdgeInsets(top: top + 68, left: 0, bottom: 12, right: 0)
        let height = max(tableBox.bounds.height, 1)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        fade.frame = tableBox.bounds
        fade.locations = [NSNumber(value: Double(top / height)), NSNumber(value: Double((top + 76) / height)),
                          NSNumber(value: Double(1 - 16 / height)), 1]
        CATransaction.commit()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        sync()
        showGreeting()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        speech.stop()
        view.endEditing(true)
    }

    /// Picks up renames and deletions made in the menu.
    func sync() {
        if let saved = ChatStore.shared.chat(chat.id) {
            chat = saved
        } else if !chat.messages.isEmpty || chat.title != "new chat" {
            chat = Chat()
        }
        refresh()
    }

    func stopSpeech() { speech.stop() }

    private func showGreeting() {
        guard rowCount == 0 else { return }
        let hour = Calendar.current.component(.hour, from: Date())
        hello.text = hour < 5 ? "good night" : hour < 12 ? "good morning" : hour < 18 ? "good afternoon" : "good evening"
        for (i, item) in greeting.arrangedSubviews.enumerated() {
            item.alpha = 0
            item.transform = CGAffineTransform(translationX: 0, y: 36).scaledBy(x: 0.92, y: 0.92)
            Theme.spring(0.9, delay: 0.1 + Double(i) * 0.12) {
                item.alpha = 1
                item.transform = .identity
            }
        }
    }

    @objc private func textChanged() {
        let empty = (field.text ?? "").isEmpty
        sendButton.isUserInteractionEnabled = !empty
        Theme.spring(0.45) {
            self.sendButton.alpha = empty ? 0 : 1
            self.sendButton.transform = empty ? CGAffineTransform(scaleX: 0.3, y: 0.3) : .identity
        }
    }

    private var rowCount: Int {
        return chat.messages.count + (pending.contains(chat.id) ? 1 : 0)
    }

    private func refresh() {
        titleButton.setTitle(chat.title.lowercased(), for: .normal)
        hint.text = Settings.model.isEmpty ? "swipe right and open ai settings to begin" : "type or tap the mic"
        greeting.isHidden = rowCount > 0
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
        cell.transform = CGAffineTransform(translationX: 0, y: 60).scaledBy(x: 0.8, y: 0.8)
        cell.alpha = 0
        Theme.spring(0.65) {
            cell.transform = .identity
            cell.alpha = 1
        }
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
            cell.show("", mine: false, typing: true)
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
        textChanged()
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
        speech.toggle(from: self, button: micButton, field: field) { [weak self] in self?.textChanged() }
    }

    func switchTo(_ new: Chat) {
        speech.stop()
        chat = new
        field.text = ""
        textChanged()
        refresh()
        showGreeting()
        tableBox.transform = CGAffineTransform(scaleX: 0.94, y: 0.94)
        tableBox.alpha = 0
        Theme.spring(0.7) {
            self.tableBox.transform = .identity
            self.tableBox.alpha = 1
        }
    }

    @objc private func newChat() { switchTo(Chat()) }

    @objc private func openMenu() { onMenu?() }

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

    @objc private func keyboard(_ note: Notification) {
        guard let frame = (note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue else { return }
        let overlap = max(0, view.bounds.maxY - view.convert(frame, from: nil).minY)
        inputBottom.constant = -(max(0, overlap - view.safeAreaInsets.bottom) + 10)
        Theme.spring {
            self.view.layoutIfNeeded()
        }
        scrollToBottom()
    }
}
