import UIKit

@UIApplicationMain
class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        CrashLogger.install()
        NotificationManager.shared.registerSettingsIfNeeded()

        UIApplication.shared.statusBarStyle = .default
        Palette.applyBarAppearance()

        window = UIWindow(frame: UIScreen.main.bounds)
        window?.backgroundColor = .white
        let root: UIViewController = MatrixSession.isConfigured ? RoomListVC() : LoginVC()
        let nav = UINavigationController(rootViewController: root)
        nav.navigationBar.barTintColor = .white
        nav.navigationBar.tintColor = Palette.accent
        nav.navigationBar.isTranslucent = false
        window?.rootViewController = nav
        window?.makeKeyAndVisible()

        return true
    }
}

// MARK: - Palette

enum Palette {
    /// Messenger Official Blue (#0084FF)
    static let accent = UIColor(red: 0.0, green: 132.0/255.0, blue: 1.0, alpha: 1.0)
    /// iOS 9 Messenger Navigation Bar (Crisp White)
    static let barBackground = UIColor.white
    static let barHairline = UIColor(red: 0.85, green: 0.85, blue: 0.87, alpha: 1.0)
    static let barTitle = UIColor(red: 0.08, green: 0.09, blue: 0.10, alpha: 1.0)
    /// Lists & previews
    static let secondaryText = UIColor(red: 0.56, green: 0.56, blue: 0.58, alpha: 1.0)
    static let separator = UIColor(red: 0.90, green: 0.90, blue: 0.92, alpha: 1.0)
    static let rowHighlight = UIColor(red: 0.95, green: 0.96, blue: 0.98, alpha: 1.0)
    static let searchField = UIColor(red: 0.94, green: 0.94, blue: 0.96, alpha: 1.0)
    /// iOS 9 Messenger Chat Screen (Pure White background + Light Gray incoming bubbles)
    static let chatBackground = UIColor.white
    static let incomingBubble = UIColor(red: 0.945, green: 0.941, blue: 0.941, alpha: 1.0)
    /// Settings-style screens
    static let groupedBackground = UIColor(red: 0.94, green: 0.94, blue: 0.96, alpha: 1.0)
    /// Leave, log out, delete, record.
    static let destructive = UIColor(red: 1.0, green: 0.23, blue: 0.19, alpha: 1.0)

    static func applyGroupedBackground(to tableView: UITableView) {
        tableView.backgroundView = nil
        tableView.backgroundColor = groupedBackground
    }

    static func applyBarAppearance() {
        let bar = UINavigationBar.appearance()
        bar.tintColor = accent
        if UINavigationBar.instancesRespond(to: NSSelectorFromString("setBarTintColor:")) {
            bar.barTintColor = barBackground
            bar.titleTextAttributes = [
                NSAttributedString.Key.foregroundColor: barTitle,
                NSAttributedString.Key.font: UIFont.boldSystemFont(ofSize: 17)
            ]
            return
        }

        let textColor = NSAttributedString.Key("TextColor")
        let shadowColor = NSAttributedString.Key("TextShadowColor")
        let font = NSAttributedString.Key("Font")
        bar.titleTextAttributes = [textColor: barTitle, shadowColor: UIColor.clear,
                                   font: UIFont.boldSystemFont(ofSize: 17)]
        bar.shadowImage = image(of: barHairline, height: 1 / UIScreen.main.scale)

        let item = UIBarButtonItem.appearance()
        let buttonFont = UIFont.systemFont(ofSize: 17)
        item.setTitleTextAttributes([textColor: accent, shadowColor: UIColor.clear,
                                     font: buttonFont], for: .normal)
        item.setTitleTextAttributes([textColor: accent.withAlphaComponent(0.3), shadowColor: UIColor.clear,
                                     font: buttonFont], for: .highlighted)
        let backLift = ((buttonFont.lineHeight - UIFont.boldSystemFont(ofSize: 12).lineHeight) / 2).rounded()
        let fill = image(of: barBackground)
        let clear = image(of: .clear)
        for metrics in [UIBarMetrics.default, .compact] {
            bar.setBackgroundImage(fill, for: metrics)
            let height: CGFloat = metrics == .default ? 30 : 24
            item.setBackButtonBackgroundImage(backChevron(height: height, color: accent),
                                              for: .normal, barMetrics: metrics)
            item.setBackButtonBackgroundImage(backChevron(height: height, color: accent.withAlphaComponent(0.3)),
                                              for: .highlighted, barMetrics: metrics)
            item.setBackButtonTitlePositionAdjustment(UIOffset(horizontal: 0, vertical: -backLift), for: metrics)
            for state in [UIControl.State.normal, .highlighted] {
                item.setBackgroundImage(clear, for: state, barMetrics: metrics)
                item.setBackgroundImage(clear, for: state, style: .done, barMetrics: metrics)
            }
        }
    }

    static func image(of color: UIColor, height: CGFloat = 1, cornerRadius: CGFloat = 0) -> UIImage? {
        let rect = CGRect(x: 0, y: 0, width: cornerRadius * 2 + 1, height: height)
        UIGraphicsBeginImageContextWithOptions(rect.size, false, 0)
        color.setFill()
        UIBezierPath(roundedRect: rect, cornerRadius: cornerRadius).fill()
        let img = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        guard cornerRadius > 0 else { return img }
        let caps = UIEdgeInsets(top: cornerRadius, left: cornerRadius, bottom: cornerRadius, right: cornerRadius)
        return img?.resizableImage(withCapInsets: caps, resizingMode: .stretch)
    }

    private static func backChevron(height: CGFloat, color: UIColor) -> UIImage? {
        let width: CGFloat = 16
        UIGraphicsBeginImageContextWithOptions(CGSize(width: width + 1, height: height), false, 0)
        let path = UIBezierPath()
        path.move(to: CGPoint(x: 11, y: height / 2 - 8))
        path.addLine(to: CGPoint(x: 3, y: height / 2))
        path.addLine(to: CGPoint(x: 11, y: height / 2 + 8))
        path.lineWidth = 2.5
        path.lineCapStyle = .round
        path.lineJoinStyle = .round
        color.setStroke()
        path.stroke()
        let img = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return img?.resizableImage(withCapInsets: UIEdgeInsets(top: 0, left: width, bottom: 0, right: 0),
                                   resizingMode: .stretch)
    }
}

extension UIImage {
    func tinted(_ color: UIColor) -> UIImage {
        UIGraphicsBeginImageContextWithOptions(size, false, scale)
        let rect = CGRect(origin: .zero, size: size)
        color.setFill()
        UIRectFill(rect)
        draw(in: rect, blendMode: .destinationIn, alpha: 1)
        let img = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return img ?? self
    }
}

extension UIBarButtonItem {
    convenience init(accentImage image: UIImage?, target: Any?, action: Selector) {
        let button = UIButton(type: .custom)
        button.frame = CGRect(x: 0, y: 0, width: 36, height: 30)
        button.setImage(image?.tinted(Palette.accent), for: .normal)
        button.addTarget(target, action: action, for: .touchUpInside)
        self.init(customView: button)
    }
}

extension UIButton {
    convenience init(plainTitle title: String, color: UIColor, font: UIFont) {
        self.init(type: .custom)
        setTitle(title, for: .normal)
        titleLabel?.font = font
        titleLabel?.backgroundColor = .clear
        setTitleColor(color, for: .normal)
        setTitleColor(color.withAlphaComponent(0.3), for: .highlighted)
        setTitleColor(color.withAlphaComponent(0.3), for: .disabled)
    }
}
