import UIKit

class LoginVC: UIViewController {

    private let softLogoutUserId: String?
    private var isSoftLogout: Bool { softLogoutUserId != nil }

    private var scrollView: UIScrollView!
    private var headlineLabel: UILabel!
    private var logoView: UIView!
    private var titleLabel: UILabel!
    private var serverField: UITextField!
    private var usernameField: UITextField!
    private var passwordField: UITextField!
    private var connectButton: UIButton!
    private var spinner: UIActivityIndicatorView!

    private var keyboardOverlap: CGFloat = 0
    private weak var activeField: UITextField?

    private let controlHeight: CGFloat = 46
    private let logoSize: CGFloat = 88
    private let logoGap: CGFloat = 14
    private let fieldGap: CGFloat = 12
    private let buttonGap: CGFloat = 20
    private let edgePadding: CGFloat = 24
    private let maxContentWidth: CGFloat = 400

    private let headlineHeight: CGFloat = 44
    private let headlineGap: CGFloat = 12

    init(softLogoutUserId: String? = nil) {
        self.softLogoutUserId = softLogoutUserId
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Messenger"
        view.backgroundColor = .white
        registerKeyboardObservers()
        buildUI()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        layoutContent()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        layoutContent()
        if isSoftLogout && passwordField.text?.isEmpty != false {
            passwordField.becomeFirstResponder()
        }
    }

    deinit { NotificationCenter.default.removeObserver(self) }

    private func buildUI() {
        scrollView = UIScrollView(frame: view.bounds)
        scrollView.backgroundColor = .clear
        scrollView.showsHorizontalScrollIndicator = false
        view.addSubview(scrollView)

        let messengerBlue = UIColor(red: 0.0, green: 132.0/255.0, blue: 1.0, alpha: 1.0)

        // شعار ماسنجر الدائري الأزرق
        logoView = UIView(frame: CGRect(x: 0, y: 0, width: logoSize, height: logoSize))
        logoView.backgroundColor = messengerBlue
        logoView.layer.cornerRadius = logoSize / 2.0

        let boltLayer = CAShapeLayer()
        let bolt = UIBezierPath()
        bolt.move(to: CGPoint(x: 47, y: 22))
        bolt.addLine(to: CGPoint(x: 24, y: 49))
        bolt.addLine(to: CGPoint(x: 42, y: 49))
        bolt.addLine(to: CGPoint(x: 38, y: 67))
        bolt.addLine(to: CGPoint(x: 64, y: 39))
        bolt.addLine(to: CGPoint(x: 46, y: 39))
        bolt.close()
        boltLayer.path = bolt.cgPath
        boltLayer.fillColor = UIColor.white.cgColor
        logoView.layer.addSublayer(boltLayer)
        scrollView.addSubview(logoView)

        titleLabel = UILabel(frame: .zero)
        titleLabel.backgroundColor = .clear
        titleLabel.text = "Messenger"
        titleLabel.font = UIFont.boldSystemFont(ofSize: 26)
        titleLabel.textColor = UIColor(red: 0.11, green: 0.12, blue: 0.13, alpha: 1.0)
        titleLabel.textAlignment = .center
        scrollView.addSubview(titleLabel)

        headlineLabel = UILabel(frame: .zero)
        headlineLabel.backgroundColor = .clear
        headlineLabel.numberOfLines = 0
        headlineLabel.textAlignment = .center
        headlineLabel.font = UIFont.systemFont(ofSize: 13.5)
        headlineLabel.textColor = Palette.secondaryText
        headlineLabel.text = isSoftLogout
            ? "انتهت الجلسة، أعد إدخال رمز الدخول أو كلمة المرور"
            : "أدخل رابط الخادم ورمز Beeper (syt_...) للمتابعة"
        scrollView.addSubview(headlineLabel)

        let defaultServer = "https://matrix." + "beeper.com"
        serverField = makeField("رابط الخادم (Homeserver URL)", secure: false)
        serverField.keyboardType = .URL
        serverField.text = (MatrixSession.homeserverURL ?? "").isEmpty ? defaultServer : MatrixSession.homeserverURL
        scrollView.addSubview(serverField)

        usernameField = makeField("اسم المستخدم (اتركه فارغاً مع رمز syt_)", secure: false)
        scrollView.addSubview(usernameField)

        passwordField = makeField("رمز الدخول السري (syt_...) أو كلمة المرور", secure: false)
        scrollView.addSubview(passwordField)

        if let userId = softLogoutUserId {
            usernameField.text = userId
            for field in [serverField, usernameField] {
                field?.isUserInteractionEnabled = false
                field?.textColor = Palette.secondaryText
            }
        }

        connectButton = UIButton(type: .custom)
        connectButton.setTitle("متابعة", for: .normal)
        connectButton.setTitleColor(.white, for: .normal)
        connectButton.setTitleColor(UIColor(white: 1.0, alpha: 0.5), for: .disabled)
        connectButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 17)
        connectButton.backgroundColor = messengerBlue
        connectButton.layer.cornerRadius = 23
        connectButton.addTarget(self, action: #selector(connectTapped), for: .touchUpInside)
        scrollView.addSubview(connectButton)

        spinner = UIActivityIndicatorView(style: .whiteLarge)
        spinner.color = messengerBlue
        spinner.hidesWhenStopped = true
        view.addSubview(spinner)
    }

    private func layoutContent() {
        guard scrollView != nil else { return }
        let bounds = view.bounds
        scrollView.frame = CGRect(x: 0, y: 0, width: bounds.width,
                                  height: max(0, bounds.height - keyboardOverlap))

        let inset = scrollView.contentInset
        let visibleHeight = scrollView.bounds.height - inset.top - inset.bottom

        let contentWidth = min(bounds.width - edgePadding * 2, maxContentWidth)
        let left = (bounds.width - contentWidth) / 2

        let formHeight = logoSize + logoGap + 32 + 8 + headlineHeight + headlineGap
            + controlHeight * 3 + fieldGap * 2 + buttonGap + controlHeight

        var y = max(edgePadding, (visibleHeight - formHeight) / 2)

        logoView.frame = CGRect(x: (bounds.width - logoSize) / 2, y: y,
                                width: logoSize, height: logoSize)
        y += logoSize + logoGap

        titleLabel.frame = CGRect(x: left, y: y, width: contentWidth, height: 32)
        y += 38

        headlineLabel.frame = CGRect(x: left, y: y, width: contentWidth, height: headlineHeight)
        y += headlineHeight + headlineGap

        for field in [serverField, usernameField, passwordField] {
            field?.frame = CGRect(x: left, y: y, width: contentWidth, height: controlHeight)
            y += controlHeight + fieldGap
        }
        y += buttonGap - fieldGap

        connectButton.frame = CGRect(x: left, y: y, width: contentWidth, height: controlHeight)
        y += controlHeight + edgePadding

        scrollView.contentSize = CGSize(width: bounds.width, height: y)
        spinner.center = CGPoint(x: bounds.width / 2, y: inset.top + visibleHeight / 2)
    }

    private func makeField(_ placeholder: String, secure: Bool) -> UITextField {
        let f = UITextField(frame: .zero)
        f.backgroundColor = Palette.groupedBackground
        f.textColor = .black
        f.contentVerticalAlignment = .center
        f.layer.cornerRadius = 10
        f.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 46))
        f.leftViewMode = .always
        f.clearButtonMode = .whileEditing
        f.isSecureTextEntry = secure
        f.autocapitalizationType = .none
        f.autocorrectionType = .no
        f.returnKeyType = .done
        f.delegate = self
        f.attributedPlaceholder = NSAttributedString(
            string: placeholder,
            attributes: [NSAttributedString.Key.foregroundColor: Palette.secondaryText]
        )
        return f
    }

    // MARK: - Keyboard avoidance

    private func registerKeyboardObservers() {
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillShow(_:)),
            name: UIResponder.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillHide(_:)),
            name: UIResponder.keyboardWillHideNotification, object: nil)
    }

    @objc private func keyboardWillShow(_ notification: Notification) {
        guard let keyboardFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        let duration = notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double ?? 0.25
        keyboardOverlap = overlap(with: keyboardFrame)
        UIView.animate(withDuration: duration) {
            self.layoutContent()
            self.scrollActiveFieldIntoView()
        }
    }

    @objc private func keyboardWillHide(_ notification: Notification) {
        let duration = notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double ?? 0.25
        keyboardOverlap = 0
        UIView.animate(withDuration: duration) { self.layoutContent() }
    }

    private func overlap(with keyboardFrame: CGRect) -> CGFloat {
        guard let window = view.window else { return keyboardFrame.height }
        let inWindow = window.convert(keyboardFrame, from: nil)
        let inView = view.convert(inWindow, from: window)
        return max(0, view.bounds.maxY - inView.minY)
    }

    private func scrollActiveFieldIntoView() {
        guard let field = activeField else { return }
        scrollView.scrollRectToVisible(field.frame.insetBy(dx: 0, dy: -edgePadding),
                                       animated: false)
    }

    // MARK: - Actions

@objc private func connectTapped() {
view.endEditing(true)
guard let raw = serverField.text, !raw.trimmingCharacters(in: .whitespaces).isEmpty else {
showAlert("الرجاء إدخال رابط الخادم."); return
}
let user = (usernameField.text ?? "").trimmingCharacters(in: .whitespaces)
let secret = (passwordField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
guard !secret.isEmpty else {
showAlert("الرجاء إدخال رمز الدخول (syt_...) أو كلمة المرور."); return
}
var homeserverURL = raw.trimmingCharacters(in: .whitespaces)
while homeserverURL.hasSuffix("/") { homeserverURL = String(homeserverURL.dropLast()) }
guard homeserverURL.hasPrefix("http://") || homeserverURL.hasPrefix("https://") else {
showAlert("يجب أن يبدأ رابط الخادم بـ https://")
return
}
setLoading(true)
// الدخول المباشر عبر رمز Beeper / Matrix Access Token (syt_...)
if secret.hasPrefix("syt_") || user.isEmpty {
let client = MatrixAPIClient(homeserverBaseURL: homeserverURL, accessToken: secret)
client.get("/_matrix/client/v3/account/whoami") { json, error in
self.setLoading(false)
if let error = error {
self.showAlert("فشل الاتصال: \(error)")
return
}
guard let json = json,
let userId = json["user_id"] as? String, !userId.isEmpty else {
self.showAlert("رمز الدخول غير صالح أو منتهي الصلاحية.")
return
}
MatrixSession.homeserverURL = homeserverURL
MatrixSession.accessToken = secret
MatrixSession.deviceId = json["device_id"] as? String
MatrixSession.userId = userId
self.navigationController?.setViewControllers([RoomListVC()], animated: true)
}
return
}
// الدخول التقليدي باسم المستخدم وكلمة المرور
let client = MatrixAPIClient(homeserverBaseURL: homeserverURL)
let body: [String: Any] = [
"type": "m.login.password",
"identifier": ["type": "m.id.user", "user": user],
"password": secret,
"initial_device_display_name": "Messenger"
]
client.post("/_matrix/client/v3/login", body: body) { json, error in
self.setLoading(false)
if let error = error {
self.showAlert("(error)")
return
}
guard let json = json,
let accessToken = json["access_token"] as? String, !accessToken.isEmpty,
let userId = json["user_id"] as? String, !userId.isEmpty else {
self.showAlert("Unexpected response from server.")
return
}
MatrixSession.homeserverURL = homeserverURL
MatrixSession.accessToken = accessToken
MatrixSession.deviceId = json["device_id"] as? String
MatrixSession.userId = userId
self.navigationController?.setViewControllers([RoomListVC()], animated: true)
}
}
private func setLoading(_ loading: Bool) {
connectButton.isEnabled = !loading
connectButton.alpha = loading ? 0.5 : 1.0
loading ? spinner.startAnimating() : spinner.stopAnimating()
}
private func showAlert(_ message: String) {
#if IOS6_TARGET
let alert = UIAlertView()
alert.title = "Messenger"
alert.message = message
alert.addButton(withTitle: "موافق")
alert.show()
#else
let alert = UIAlertController(title: "Messenger", message: message, preferredStyle: .alert)
alert.addAction(UIAlertAction(title: "موافق", style: .default))
present(alert, animated: true)
#endif
}
}
extension LoginVC: UITextFieldDelegate {
func textFieldShouldReturn(_ textField: UITextField) -> Bool {
textField.resignFirstResponder()
return true
}
func textFieldDidBeginEditing(_ textField: UITextField) {
activeField = textField
}
func textFieldDidEndEditing(_ textField: UITextField) {
if activeField === textField { activeField = nil }
}
}
