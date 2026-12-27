import UIKit

enum Theme {
    static let silver = UIColor(white: 0.78, alpha: 1)
    static let grey = UIColor(white: 0.45, alpha: 1)
    static let dim = UIColor(white: 0.65, alpha: 1)
    static let fill = UIColor(white: 1, alpha: 0.12)

    // The system font is SF Pro Text / Display on Apple devices.
    static func font(_ size: CGFloat, _ weight: UIFont.Weight = .semibold) -> UIFont {
        return UIFont.systemFont(ofSize: size, weight: weight)
    }

    static func icon(_ name: String) -> UIImage? {
        return UIImage(named: name)?.withRenderingMode(.alwaysTemplate)
    }

    static func spring(_ duration: TimeInterval = 0.5, delay: TimeInterval = 0, _ animations: @escaping () -> Void, completion: ((Bool) -> Void)? = nil) {
        UIView.animate(withDuration: duration, delay: delay, usingSpringWithDamping: 0.72,
                       initialSpringVelocity: 0.6, options: [.allowUserInteraction, .beginFromCurrentState],
                       animations: animations, completion: completion)
    }

    static func bounce(_ view: UIView) {
        view.transform = CGAffineTransform(scaleX: 0.82, y: 0.82)
        spring { view.transform = .identity }
    }

    static func applyAppearance() {
        let bar = UINavigationBar.appearance()
        bar.barStyle = .black
        bar.tintColor = .white
        bar.setBackgroundImage(UIImage(), for: .default)
        bar.shadowImage = UIImage()
        bar.titleTextAttributes = [.foregroundColor: UIColor.white, .font: font(17, .bold)]
        UIBarButtonItem.appearance().setTitleTextAttributes([.font: font(16)], for: .normal)
    }
}
