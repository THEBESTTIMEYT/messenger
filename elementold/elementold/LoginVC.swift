import UIKit

class LoginVC: UIViewController, UITextFieldDelegate {

    private let scrollView = UIScrollView()
    private let logoView = UIView()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let serverField = UITextField()
    private let userField = UITextField()
    private let passField = UITextField()
    private let loginButton = UIButton(type: .system)
    private let spinner = UIActivityIndicatorView(style: .white)

    convenience init(softLogoutUserId: String? = nil) {
        self.init(nibName: nil, bundle: nil)
        if let u = softLogoutUserId { self.userField.text = u }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        setupUI()
        let tap = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
    }

    private func setupUI() {
        scrollView.frame = view.bounds
        scrollView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(scrollView)

        let w = min(view.bounds.width - 48, 360)
        let x = (view.bounds.width - w) / 2
        var y: CGFloat = 64

        logoView.frame = CGRect(x: (view.bounds.width - 76) / 2, y: y, width: 76, height: 76)
        logoView.backgroundColor = UIColor(red: 0.0, green: 0.52, blue: 1.0, alpha: 1.0)
        logoView.layer.cornerRadius = 38
        let bolt = UILabel(frame: logoView.bounds)
        bolt.text = "⚡"
        bolt.textAlignment = .center
        bolt.font = UIFont.systemFont(ofSize: 36)
        logoView.addSubview(bolt)
        scrollView.addSubview(logoView)
        y += 92

        titleLabel.frame = CGRect(x: x, y: y, width: w, height: 34)
        titleLabel.text = "Messenger"
        titleLabel.font = UIFont.boldSystemFont(ofSize: 28)
        titleLabel.textAlignment = .center
        titleLabel.textColor = .black
        scrollView.addSubview(titleLabel)
        y += 40

        subtitleLabel.frame = CGRect(x: x, y: y, width: w, height: 22)
        subtitleLabel.text = "أدخل رابط الخادم ورمز Beeper (syt_...) للمتابعة"
        subtitleLabel.font = UIFont.systemFont(ofSize: 13)
        subtitleLabel.textAlignment = .center
        subtitleLabel.textColor = .gray
        scrollView.addSubview(subtitleLabel)
        y += 36

        let defaultServer = "https://beeper.com"
        let saved = MatrixSession.homeserverURL ?? ""
        serverField.text = saved.isEmpty ? defaultServer : saved
        styleField(serverField, placeholder: "https://beeper.com", frame: CGRect(x: x, y: y, width: w, height: 46))
        serverField.keyboardType = .URL
        scrollView.addSubview(serverField)
        y += 58

        styleField(userField, placeholder: "اسم المستخدم (اتركه فارغاً مع رمز syt_)", frame: CGRect(x: x, y: y, width: w, height: 46))
        scrollView.addSubview(userField)
        y += 58

        styleField(passField, placeholder: "رمز الدخول السري (syt_...) أو كلمة المرور", frame: CGRect(x: x, y: y, width: w, height: 46))
        passField.isSecureTextEntry = false
        scrollView.addSubview(passField)
        y += 66

        loginButton.frame = CGRect(x: x, y: y, width: w, height: 48)
        loginButton.backgroundColor = UIColor(red: 0.0, green: 0.52, blue: 1.0, alpha: 1.0)
        loginButton.setTitle("متابعة", for: .normal)
        loginButton.setTitleColor(.white, for: .normal)
        loginButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 17)
        loginButton.layer.cornerRadius = 24
        loginButton.addTarget(self, action: #selector(handleLogin), for: .touchUpInside)
        scrollView.addSubview(loginButton)

        spinner.center = CGPoint(x: loginButton.bounds.width - 28, y: loginButton.bounds.height / 2)
        spinner.hidesWhenStopped = true
        loginButton.addSubview(spinner)

        scrollView.contentSize = CGSize(width: view.bounds.width, height: y + 100)
    }

    private func styleField(_ tf: UITextField, placeholder: String, frame: CGRect) {
        tf.frame = frame
        tf.placeholder = placeholder
        tf.backgroundColor = UIColor(white: 0.95, alpha: 1.0)
        tf.layer.cornerRadius = 12
        tf.font = UIFont.systemFont(ofSize: 15)
        tf.autocapitalizationType = .none
        tf.autocorrectionType = .no
        tf.delegate = self
        let pad = UIView(frame: CGRect(x: 0, y: 0, width: 14, height: 46))
        tf.leftView = pad
        tf.leftViewMode = .always
    }

    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }

    @objc private func handleLogin() {
        dismissKeyboard()
        var hs = (serverField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if hs.isEmpty { hs = "https://beeper.com" }
        if !hs.hasPrefix("http") { hs = "https://" + hs }
        while hs.hasSuffix("/") { hs.removeLast() }

        let user = (userField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let secret = (passField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

        guard !secret.isEmpty else {
            showAlert("الرجاء لصق رمز الدخول (syt_...) أو كلمة المرور.")
            return
        }

        setLoading(true)

        if secret.hasPrefix("syt_") || user.isEmpty {
            loginWithTokenViaCurl(homeserver: hs, token: secret)
        } else {
            loginWithPasswordViaCurl(homeserver: hs, user: user, password: secret)
        }
    }

    private func loginWithTokenViaCurl(homeserver: String, token: String) {
        DispatchQueue.global(qos: .userInitiated).async {
            let cleanHS = homeserver.contains("://beeper.com") ? "https://beeper.com" : homeserver
            let urlStr = "\(cleanHS)/_matrix/client/v3/account/whoami"
            let res = CurlHTTP.request(method: "GET", url: urlStr, headers: ["Authorization": "Bearer \(token)", "Accept": "application/json"], body: nil)
            DispatchQueue.main.async {
                self.setLoading(false)
                if res.statusCode == 200,
                   let data = res.body,
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let userId = json["user_id"] as? String {
                    let devId = (json["device_id"] as? String) ?? "IOS9_MESSENGER"
                    self.finishLogin(homeserver: cleanHS, userId: userId, accessToken: token, deviceId: devId)
                } else {
                    let errTxt = res.error ?? "HTTP \(res.statusCode)"
                    self.showAlert("فشل التحقق عبر Curl (\(errTxt))\nتأكد من نسخ الرمز syt_ كاملاً.")
                }
            }
        }
    }

    private func loginWithPasswordViaCurl(homeserver: String, user: String, password: String) {
        DispatchQueue.global(qos: .userInitiated).async {
            let cleanHS = homeserver.contains("://beeper.com") ? "https://beeper.com" : homeserver
            let urlStr = "\(cleanHS)/_matrix/client/r0/login"
            let payload: [String: Any] = [
                "type": "m.login.password",
                "identifier": ["type": "m.id.user", "user": user],
                "password": password,
                "initial_device_display_name": "Messenger iPad"
            ]
            let bodyData = try? JSONSerialization.data(withJSONObject: payload)
            let res = CurlHTTP.request(method: "POST", url: urlStr, headers: ["Content-Type": "application/json"], body: bodyData)
            DispatchQueue.main.async {
                self.setLoading(false)
                if res.statusCode == 200,
                   let data = res.body,
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let token = json["access_token"] as? String,
                   let userId = json["user_id"] as? String {
                    let devId = (json["device_id"] as? String) ?? "IOS9_MESSENGER"
                    self.finishLogin(homeserver: cleanHS, userId: userId, accessToken: token, deviceId: devId)
                } else {
                    let errTxt = res.error ?? "HTTP \(res.statusCode)"
                    self.showAlert("فشل الدخول (\(errTxt))")
                }
            }
        }
    }

    private func finishLogin(homeserver: String, userId: String, accessToken: String, deviceId: String) {
        MatrixSession.homeserverURL = homeserver
        MatrixSession.userId = userId
        MatrixSession.accessToken = accessToken
        MatrixSession.deviceId = deviceId
        MatrixSession.save()

        let roomsVC = RoomsListVC()
        let nav = UINavigationController(rootViewController: roomsVC)
        if let win = UIApplication.shared.keyWindow {
            win.rootViewController = nav
            win.makeKeyAndVisible()
        } else {
            present(nav, animated: true, completion: nil)
        }
    }

    private func setLoading(_ loading: Bool) {
        loginButton.isEnabled = !loading
        loginButton.alpha = loading ? 0.7 : 1.0
        if loading { spinner.startAnimating() } else { spinner.stopAnimating() }
    }

    private func showAlert(_ msg: String) {
        let alert = UIAlertController(title: "Messenger", message: msg, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "موافق", style: .default, handler: nil))
        present(alert, animated: true, completion: nil)
    }
}
