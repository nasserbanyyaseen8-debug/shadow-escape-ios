import UIKit
import ObjectiveC

enum Theme {
    static let deep = UIColor(red: 0.035, green: 0.055, blue: 0.060, alpha: 1)
    static let panel = UIColor(red: 0.11, green: 0.15, blue: 0.155, alpha: 0.90)
    static let panelLight = UIColor(red: 0.19, green: 0.24, blue: 0.24, alpha: 0.94)
    static let mint = UIColor(red: 0.66, green: 0.85, blue: 0.76, alpha: 1)
    static let gold = UIColor(red: 0.91, green: 0.79, blue: 0.50, alpha: 1)
    static let cream = UIColor(red: 0.92, green: 0.92, blue: 0.86, alpha: 1)
    static let line = UIColor(red: 0.70, green: 0.84, blue: 0.76, alpha: 0.42)

    static func background(in view: UIView) {
        if view.viewWithTag(900) != nil { return }
        let iv = UIImageView(image: UIImage(named: "background"))
        iv.tag = 900
        iv.contentMode = .scaleAspectFill
        iv.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(iv)
        NSLayoutConstraint.activate([
            iv.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            iv.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            iv.topAnchor.constraint(equalTo: view.topAnchor),
            iv.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        let shade = UIView()
        shade.tag = 901
        shade.backgroundColor = UIColor.black.withAlphaComponent(0.32)
        shade.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(shade)
        NSLayoutConstraint.activate([
            shade.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            shade.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            shade.topAnchor.constraint(equalTo: view.topAnchor),
            shade.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        view.sendSubviewToBack(shade)
        view.sendSubviewToBack(iv)
    }

    static func haptic() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}

private var actionKey: UInt8 = 0

final class ActionBlock: NSObject {
    let block: () -> Void
    init(_ block: @escaping () -> Void) { self.block = block; super.init() }
    @objc func fire() {
        Theme.haptic()
        block()
    }
}

extension UIImage {
    static func solid(_ color: UIColor) -> UIImage {
        let rect = CGRect(x: 0, y: 0, width: 1, height: 1)
        UIGraphicsBeginImageContext(rect.size)
        color.setFill()
        UIRectFill(rect)
        let image = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return image ?? UIImage()
    }
}

func makeLabel(_ text: String, size: CGFloat = 20, color: UIColor = Theme.cream, weight: UIFont.Weight = .regular) -> UILabel {
    let label = UILabel()
    label.text = text
    label.font = UIFont.systemFont(ofSize: size, weight: weight)
    label.textColor = color
    label.numberOfLines = 0
    return label
}

func makeCard() -> UIView {
    let v = UIView()
    v.backgroundColor = Theme.panel
    v.layer.cornerRadius = 22
    v.layer.borderWidth = 1
    v.layer.borderColor = Theme.line.cgColor
    v.layer.shadowColor = UIColor.black.cgColor
    v.layer.shadowOpacity = 0.42
    v.layer.shadowRadius = 18
    v.layer.shadowOffset = CGSize(width: 0, height: 10)
    return v
}

enum ButtonStyle {
    case primary, secondary, danger

    var normal: UIColor {
        switch self {
        case .primary: return Theme.mint
        case .secondary: return Theme.panelLight
        case .danger: return UIColor(red: 0.55, green: 0.22, blue: 0.24, alpha: 0.95)
        }
    }

    var text: UIColor {
        switch self {
        case .primary: return Theme.deep
        case .secondary, .danger: return Theme.cream
        }
    }
}

func makeButton(_ title: String, _ action: @escaping () -> Void, height: CGFloat = 58, style: ButtonStyle = .primary) -> UIButton {
    let button = UIButton(type: .custom)
    button.setTitle(title, for: .normal)
    button.titleLabel?.font = UIFont.systemFont(ofSize: 19, weight: .bold)
    button.titleLabel?.numberOfLines = 2
    button.titleLabel?.textAlignment = .center
    button.setTitleColor(style.text, for: .normal)
    button.setTitleColor(Theme.cream, for: .highlighted)
    button.setBackgroundImage(UIImage.solid(style.normal), for: .normal)
    button.setBackgroundImage(UIImage.solid(style.normal.withAlphaComponent(0.72)), for: .highlighted)
    button.setBackgroundImage(UIImage.solid(UIColor(white: 0.3, alpha: 0.5)), for: .disabled)
    button.layer.cornerRadius = 16
    button.layer.masksToBounds = true
    button.layer.borderWidth = 1
    button.layer.borderColor = Theme.line.cgColor
    button.heightAnchor.constraint(equalToConstant: height).isActive = true
    let holder = ActionBlock(action)
    objc_setAssociatedObject(button, &actionKey, holder, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    button.addTarget(holder, action: #selector(ActionBlock.fire), for: .touchUpInside)
    return button
}
