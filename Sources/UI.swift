import UIKit
import ObjectiveC

private var actionKey: UInt8 = 0

final class ActionBlock: NSObject {
    let block: () -> Void
    init(_ b: @escaping () -> Void) { block = b; super.init() }
    @objc func fire() { block() }
}

func makeButton(_ title: String, _ action: @escaping () -> Void, height: CGFloat = 58) -> UIButton {
    let b = UIButton(type: .custom)
    b.setTitle(title, for: .normal)
    b.titleLabel?.font = UIFont.systemFont(ofSize: 20, weight: .semibold)
    b.titleLabel?.numberOfLines = 2
    b.titleLabel?.textAlignment = .center
    b.setTitleColor(.white, for: .normal)
    b.setBackgroundImage(UIImage.solid(.init(red: 0.08, green: 0.15, blue: 0.28, alpha: 0.96)), for: .normal)
    b.setBackgroundImage(UIImage.solid(.init(red: 0.16, green: 0.37, blue: 0.60, alpha: 1)), for: .highlighted)
    b.layer.cornerRadius = 14
    b.layer.masksToBounds = true
    b.layer.borderWidth = 1.5
    b.layer.borderColor = UIColor(red: 0.30, green: 0.70, blue: 1.0, alpha: 0.65).cgColor
    b.heightAnchor.constraint(equalToConstant: height).isActive = true
    let a = ActionBlock(action)
    objc_setAssociatedObject(b, &actionKey, a, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    b.addTarget(a, action: #selector(ActionBlock.fire), for: .touchUpInside)
    return b
}

extension UIImage {
    static func solid(_ color: UIColor) -> UIImage {
        let r = CGRect(x: 0, y: 0, width: 1, height: 1)
        UIGraphicsBeginImageContext(r.size)
        color.setFill()
        UIRectFill(r)
        let img = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return img ?? UIImage()
    }
}

func makeLabel(_ text: String, size: CGFloat = 20, color: UIColor = .white, weight: UIFont.Weight = .regular) -> UILabel {
    let l = UILabel()
    l.text = text
    l.font = UIFont.systemFont(ofSize: size, weight: weight)
    l.textColor = color
    l.numberOfLines = 0
    return l
}

class BaseViewController: UIViewController {
    let screenTitle: String
    private let gradient = CAGradientLayer()

    init(_ title: String) {
        screenTitle = title
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.02, green: 0.03, blue: 0.08, alpha: 1)
        gradient.colors = [
            UIColor(red: 0.02, green: 0.04, blue: 0.11, alpha: 1).cgColor,
            UIColor(red: 0.05, green: 0.10, blue: 0.20, alpha: 1).cgColor,
            UIColor(red: 0.02, green: 0.02, blue: 0.06, alpha: 1).cgColor,
        ]
        gradient.frame = view.bounds
        view.layer.insertSublayer(gradient, at: 0)
        navigationController?.isNavigationBarHidden = true
        setupTop()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        gradient.frame = view.bounds
    }

    override var prefersStatusBarHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }
    override var shouldAutorotate: Bool { true }

    private func setupTop() {
        let bar = UIView()
        bar.translatesAutoresizingMaskIntoConstraints = false
        bar.backgroundColor = UIColor.black.withAlphaComponent(0.25)
        bar.layer.cornerRadius = 16
        view.addSubview(bar)
        NSLayoutConstraint.activate([
            bar.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 22),
            bar.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -22),
            bar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
            bar.heightAnchor.constraint(equalToConstant: 58),
        ])
        let title = makeLabel(screenTitle, size: 24, color: UIColor(red: 0.65, green: 0.90, blue: 1, alpha: 1), weight: .bold)
        title.translatesAutoresizingMaskIntoConstraints = false
        bar.addSubview(title)
        let gems = makeLabel("💎 \(GameState.shared.save.gems)", size: 20, color: UIColor(red: 1, green: 0.86, blue: 0.35, alpha: 1), weight: .bold)
        gems.translatesAutoresizingMaskIntoConstraints = false
        bar.addSubview(gems)
        NSLayoutConstraint.activate([
            title.leadingAnchor.constraint(equalTo: bar.leadingAnchor, constant: 18),
            title.centerYAnchor.constraint(equalTo: bar.centerYAnchor),
            gems.trailingAnchor.constraint(equalTo: bar.trailingAnchor, constant: -18),
            gems.centerYAnchor.constraint(equalTo: bar.centerYAnchor),
        ])
        if navigationController?.viewControllers.count ?? 0 > 1 {
            let back = makeButton(GameState.shared.txt("رجوع", "Back"), { [weak self] in
                self?.navigationController?.popViewController(animated: true)
            }, height: 42)
            back.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .bold)
            back.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(back)
            NSLayoutConstraint.activate([
                back.centerXAnchor.constraint(equalTo: bar.centerXAnchor),
                back.centerYAnchor.constraint(equalTo: bar.centerYAnchor),
                back.widthAnchor.constraint(equalToConstant: 130),
            ])
        }
    }
}

final class MainMenuViewController: UIViewController {
    private let bg = CAGradientLayer()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.015, green: 0.025, blue: 0.06, alpha: 1)
        navigationController?.isNavigationBarHidden = true
        bg.frame = view.bounds
        bg.colors = [
            UIColor(red: 0.02, green: 0.13, blue: 0.26, alpha: 1).cgColor,
            UIColor(red: 0.03, green: 0.04, blue: 0.10, alpha: 1).cgColor,
            UIColor.black.cgColor,
        ]
        view.layer.insertSublayer(bg, at: 0)
        let left = UIView()
        left.backgroundColor = UIColor.black.withAlphaComponent(0.32)
        left.layer.cornerRadius = 24
        left.layer.borderWidth = 1
        left.layer.borderColor = UIColor(red: 0.30, green: 0.70, blue: 1.0, alpha: 0.25).cgColor
        left.layer.shadowColor = UIColor.black.cgColor
        left.layer.shadowOpacity = 0.55
        left.layer.shadowRadius = 22
        left.layer.shadowOffset = CGSize(width: 0, height: 12)
        let logo = makeLabel("SHADOW\nESCAPE", size: 54, color: UIColor(red: 0.58, green: 0.90, blue: 1, alpha: 1), weight: .heavy)
        logo.textAlignment = .center
        let sub = makeLabel(GameState.shared.txt("غرف هروب منظور أول • ألغاز وأشياء مخفية", "First-person escape rooms • puzzles & hidden objects"), size: 19, color: .lightGray)
        sub.textAlignment = .center
        let gems = makeLabel("💎 \(GameState.shared.save.gems)", size: 28, color: UIColor(red: 1, green: 0.86, blue: 0.35, alpha: 1), weight: .bold)
        gems.textAlignment = .center
        var done = 0
        for ch in 0..<6 { for idx in 1...50 where GameState.shared.save.isDone(ch, idx) { done += 1 } }
        let progress = makeLabel("\(GameState.shared.txt("المكتمل", "COMPLETED")) \(done)/300", size: 17, color: UIColor(red: 0.45, green: 0.95, blue: 0.70, alpha: 1), weight: .bold)
        progress.textAlignment = .center
        let rights = makeLabel("جميع الحقوق محفوظة لـ ناصر بني ياسين", size: 15, color: UIColor(white: 0.65, alpha: 1))
        rights.textAlignment = .center
        let lv = UIStackView(arrangedSubviews: [logo, sub, gems, progress, rights])
        lv.axis = .vertical
        lv.spacing = 18
        lv.translatesAutoresizingMaskIntoConstraints = false
        left.addSubview(lv)
        let right = UIStackView()
        right.axis = .vertical
        right.spacing = 12
        right.addArrangedSubview(makeButton(GameState.shared.txt("اللعب", "PLAY"), { [weak self] in
            self?.navigationController?.pushViewController(ChapterViewController(), animated: true)
        }, height: 62))
        right.addArrangedSubview(makeButton(GameState.shared.txt("التحدي اليومي", "DAILY CHALLENGE"), { [weak self] in
            self?.navigationController?.pushViewController(DailyViewController(), animated: true)
        }, height: 58))
        right.addArrangedSubview(makeButton(GameState.shared.txt("المتجر والشحن", "SHOP / TOP-UP"), { [weak self] in
            self?.navigationController?.pushViewController(ShopViewController(), animated: true)
        }, height: 58))
        right.addArrangedSubview(makeButton(GameState.shared.txt("الإعدادات", "SETTINGS"), { [weak self] in
            self?.navigationController?.pushViewController(SettingsViewController(), animated: true)
        }, height: 58))
        right.addArrangedSubview(makeButton(GameState.shared.txt("كيفية اللعب", "HOW TO PLAY"), { [weak self] in
            self?.navigationController?.pushViewController(HowViewController(), animated: true)
        }, height: 58))
        right.addArrangedSubview(makeButton(GameState.shared.txt("الشكر والتقدير", "CREDITS"), { [weak self] in
            self?.navigationController?.pushViewController(CreditsViewController(), animated: true)
        }, height: 58))
        left.translatesAutoresizingMaskIntoConstraints = false
        right.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(left)
        view.addSubview(right)
        NSLayoutConstraint.activate([
            left.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 40),
            left.trailingAnchor.constraint(equalTo: view.centerXAnchor, constant: -30),
            left.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 40),
            left.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -40),
            lv.centerXAnchor.constraint(equalTo: left.centerXAnchor),
            lv.centerYAnchor.constraint(equalTo: left.centerYAnchor),
            lv.leadingAnchor.constraint(greaterThanOrEqualTo: left.leadingAnchor, constant: 20),
            lv.trailingAnchor.constraint(lessThanOrEqualTo: left.trailingAnchor, constant: -20),
            right.leadingAnchor.constraint(equalTo: view.centerXAnchor, constant: 30),
            right.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -40),
            right.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
    }
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        bg.frame = view.bounds
    }
    override var prefersStatusBarHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }
}

final class ChapterViewController: BaseViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        let scroll = UIScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)
        NSLayoutConstraint.activate([
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 82),
            scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -24),
        ])
        let grid = UIStackView()
        grid.axis = .vertical
        grid.spacing = 16
        grid.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(grid)
        NSLayoutConstraint.activate([
            grid.leadingAnchor.constraint(equalTo: scroll.leadingAnchor),
            grid.trailingAnchor.constraint(equalTo: scroll.trailingAnchor),
            grid.topAnchor.constraint(equalTo: scroll.topAnchor),
            grid.bottomAnchor.constraint(equalTo: scroll.bottomAnchor),
            grid.widthAnchor.constraint(equalTo: scroll.widthAnchor),
        ])
        for row in stride(from: 0, to: 6, by: 3) {
            let h = UIStackView()
            h.axis = .horizontal
            h.distribution = .fillEqually
            h.spacing = 16
            for ch in row..<min(row + 3, 6) {
                var done = 0
                for lv in 1...50 where GameState.shared.save.isDone(ch, lv) { done += 1 }
                let open = GameState.shared.save.chapterOpen(ch)
                let name = GameState.shared.arabic ? chapterNamesAr[ch] : chapterNamesEn[ch]
                let desc = GameState.shared.arabic ? chapterDescAr[ch] : chapterDescEn[ch]
                let title = "\(open ? "" : "🔒 ")\(name)\n\(desc)\n\(done)/50"
                let b = makeButton(title, { [weak self] in
                    guard open else { return }
                    GameState.shared.chapter = ch
                    self?.navigationController?.pushViewController(LevelViewController(ch), animated: true)
                }, height: 150)
                b.isEnabled = open
                h.addArrangedSubview(b)
            }
            grid.addArrangedSubview(h)
        }
    }
    init() { super.init(GameState.shared.txt("الفصول الستة", "SIX CHAPTERS")) }
    required init?(coder: NSCoder) { fatalError() }
}

final class LevelViewController: BaseViewController {
    let ch: Int
    init(_ chapter: Int) {
        ch = chapter
        super.init(GameState.shared.txt("المستويات", "LEVELS"))
    }
    required init?(coder: NSCoder) { fatalError() }
    override func viewDidLoad() {
        super.viewDidLoad()
        let scroll = UIScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)
        NSLayoutConstraint.activate([
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 82),
            scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -24),
        ])
        let grid = UIStackView()
        grid.axis = .vertical
        grid.spacing = 10
        grid.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(grid)
        NSLayoutConstraint.activate([
            grid.leadingAnchor.constraint(equalTo: scroll.leadingAnchor),
            grid.trailingAnchor.constraint(equalTo: scroll.trailingAnchor),
            grid.topAnchor.constraint(equalTo: scroll.topAnchor),
            grid.bottomAnchor.constraint(equalTo: scroll.bottomAnchor),
            grid.widthAnchor.constraint(equalTo: scroll.widthAnchor),
        ])
        for row in stride(from: 1, to: 51, by: 10) {
            let h = UIStackView()
            h.axis = .horizontal
            h.distribution = .fillEqually
            h.spacing = 8
            for lv in row..<min(row + 10, 51) {
                let open = GameState.shared.save.levelOpen(ch, lv)
                let s = GameState.shared.save.starCount(ch, lv)
                let stars = s > 0 ? String(repeating: "★", count: s) : (open ? "•" : "🔒")
                let chapter = ch
                let b = makeButton("\(lv)\n\(stars)", { [weak self] in
                    guard open else { return }
                    GameState.shared.start(chapter, lv)
                    self?.navigationController?.pushViewController(GameViewController(), animated: true)
                }, height: 72)
                b.isEnabled = open
                b.titleLabel?.font = UIFont.systemFont(ofSize: 17, weight: .bold)
                h.addArrangedSubview(b)
            }
            grid.addArrangedSubview(h)
        }
    }
}

final class ShopViewController: BaseViewController {
    override init(_ title: String = GameState.shared.txt("المتجر والشحن", "SHOP / TOP-UP")) { super.init(title) }
    required init?(coder: NSCoder) { fatalError() }
    override func viewDidLoad() {
        super.viewDidLoad()
        let left = UIScrollView(); let right = UIScrollView()
        left.translatesAutoresizingMaskIntoConstraints = false
        right.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(left); view.addSubview(right)
        NSLayoutConstraint.activate([
            left.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            left.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.48),
            left.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 82),
            left.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -24),
            right.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            right.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.48),
            right.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 82),
            right.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -24),
        ])
        let l = UIStackView(); l.axis = .vertical; l.spacing = 10; l.translatesAutoresizingMaskIntoConstraints = false; left.addSubview(l)
        NSLayoutConstraint.activate([l.leadingAnchor.constraint(equalTo: left.leadingAnchor), l.trailingAnchor.constraint(equalTo: left.trailingAnchor), l.topAnchor.constraint(equalTo: left.topAnchor), l.bottomAnchor.constraint(equalTo: left.bottomAnchor), l.widthAnchor.constraint(equalTo: left.widthAnchor)])
        l.addArrangedSubview(makeLabel(GameState.shared.txt("شحن الجواهر", "GEM TOP-UP"), size: 26, color: UIColor(red: 1, green: 0.86, blue: 0.35, alpha: 1), weight: .bold))
        for p in gemPacks {
            let name = GameState.shared.arabic ? p.ar : p.en
            l.addArrangedSubview(makeButton("\(name) | \(p.price) → 💎 \(p.gems)", { [weak self] in
                GameState.shared.save.addGems(p.gems)
                Sound.shared.play("pickup")
                self?.refresh()
            }))
        }
        l.addArrangedSubview(makeLabel(GameState.shared.txt("شراء مميزات", "FEATURES"), size: 26, color: UIColor(red: 0.55, green: 0.9, blue: 1, alpha: 1), weight: .bold))
        for f in featurePacks {
            let owned = GameState.shared.save.owns(f.id)
            let name = GameState.shared.arabic ? f.ar : f.en
            let d = GameState.shared.arabic ? f.descAr : f.descEn
            let b = makeButton("\(owned ? "✔ " : "")\(name) | \(f.price)\n\(d)", { [weak self] in
                GameState.shared.save.grant(f.id)
                Sound.shared.play("pickup")
                self?.refresh()
            })
            b.isEnabled = !owned
            l.addArrangedSubview(b)
        }
        let r = UIStackView(); r.axis = .vertical; r.spacing = 10; r.translatesAutoresizingMaskIntoConstraints = false; right.addSubview(r)
        NSLayoutConstraint.activate([r.leadingAnchor.constraint(equalTo: right.leadingAnchor), r.trailingAnchor.constraint(equalTo: right.trailingAnchor), r.topAnchor.constraint(equalTo: right.topAnchor), r.bottomAnchor.constraint(equalTo: right.bottomAnchor), r.widthAnchor.constraint(equalTo: right.widthAnchor)])
        r.addArrangedSubview(makeLabel(GameState.shared.txt("أشياء بالجواهر", "ITEMS FOR GEMS"), size: 26, color: UIColor(red: 0.55, green: 0.9, blue: 1, alpha: 1), weight: .bold))
        let items: [(String, String, String, Int)] = [
            ("hint", GameState.shared.txt("تلميح", "Hint"), GameState.shared.txt("تلميح", "Hint"), 30),
            ("skip", GameState.shared.txt("تخطي غرفة", "Skip room"), GameState.shared.txt("تخطي غرفة", "Skip room"), 90),
            ("time", GameState.shared.txt("+60 ثانية", "+60 seconds"), GameState.shared.txt("+60 ثانية", "+60 seconds"), 45),
            ("map", GameState.shared.txt("خريطة", "Map"), GameState.shared.txt("خريطة", "Map"), 60),
        ]
        for it in items {
            r.addArrangedSubview(makeButton("\(it.2) | 💎 \(it.3) | ×\(GameState.shared.save.item(it.0))", { [weak self] in
                _ = GameState.shared.save.buyItem(it.0, cost: it.3)
                Sound.shared.play("pickup")
                self?.refresh()
            }))
        }
        r.addArrangedSubview(makeLabel(GameState.shared.txt("الدفع هنا تجريبي ويضيف الجواهر مباشرة", "Demo payment adds gems instantly"), size: 15, color: .lightGray))
    }
    func refresh() {
        let vc = ShopViewController()
        navigationController?.setViewControllers([navigationController!.viewControllers[0], vc], animated: false)
    }
}

final class SettingsViewController: BaseViewController {
    override init(_ title: String = GameState.shared.txt("الإعدادات", "SETTINGS")) { super.init(title) }
    required init?(coder: NSCoder) { fatalError() }
    override func viewDidLoad() {
        super.viewDidLoad()
        let v = UIStackView(); v.axis = .vertical; v.spacing = 14; v.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(v)
        NSLayoutConstraint.activate([
            v.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            v.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            v.widthAnchor.constraint(equalToConstant: 620),
        ])
        v.addArrangedSubview(makeButton("\(GameState.shared.txt("اللغة", "Language")): \(GameState.shared.arabic ? "العربية" : "English")", { [weak self] in
            GameState.shared.save.arabic = !GameState.shared.save.arabic
            GameState.shared.save.save()
            self?.refresh()
        }))
        v.addArrangedSubview(makeButton("\(GameState.shared.txt("الموسيقى", "Music")): \(GameState.shared.save.music ? "ON" : "OFF")", { [weak self] in
            GameState.shared.save.music = !GameState.shared.save.music
            GameState.shared.save.save()
            Sound.shared.apply()
            self?.refresh()
        }))
        v.addArrangedSubview(makeButton("\(GameState.shared.txt("المؤثرات", "SFX")): \(GameState.shared.save.sfx ? "ON" : "OFF")", { [weak self] in
            GameState.shared.save.sfx = !GameState.shared.save.sfx
            GameState.shared.save.save()
            self?.refresh()
        }))
        v.addArrangedSubview(makeButton(GameState.shared.txt("مسح التقدم", "RESET PROGRESS"), { [weak self] in
            GameState.shared.save.reset()
            self?.refresh()
        }))
    }
    func refresh() {
        navigationController?.setViewControllers([navigationController!.viewControllers[0], SettingsViewController()], animated: false)
    }
}

final class HowViewController: BaseViewController {
    override init(_ title: String = GameState.shared.txt("كيفية اللعب", "HOW TO PLAY")) { super.init(title) }
    required init?(coder: NSCoder) { fatalError() }
    override func viewDidLoad() {
        super.viewDidLoad()
        let tv = UITextView()
        tv.isEditable = false
        tv.backgroundColor = UIColor.black.withAlphaComponent(0.25)
        tv.textColor = .white
        tv.font = UIFont.systemFont(ofSize: 19)
        tv.layer.cornerRadius = 16
        tv.text = GameState.shared.arabic ? """
١) العصا اليسرى: تحرّك. اسحب يمين الشاشة: تنظر.
٢) زر تفاعل أو الضغط وسط الشاشة: تفتح الشيء الذي تنظر إليه.
٣) اجمع المفاتيح وافتح الباب للهروب.
٤) المفاتيح: اضغطها حتى تتطابق مع التلميح.
٥) الأرقام: اكتب الرمز واضغط OK.
٦) الصناديق: اضغطها حتى تصعد على الطبق المطلوب.
٧) المرايا: دوّرها حتى يصبح الشعاع أخضر.
٨) الذاكرة: تذكّر الترتيب ثم اضغط بالترتيب.
٩) صمامات، أسلاك، رموز، خزنة: ألغاز إضافية في المستويات العالية.
١٠) التلميح يكلف جوهرة أو عنصر تلميح.
""" : """
1) Left stick moves, drag right side to look.
2) INTERACT or tap center uses what you see.
3) Find keys and open the door.
4) Switches: match the clue pattern.
5) Keypad: type the code and press OK.
6) Crates: cycle each crate onto its numbered plate.
7) Mirrors: rotate until the beam turns green.
8) Memory: watch the order, then repeat it.
9) Valves, wires, symbols and safe dials appear in later rooms.
10) Hints cost gems or hint items.
"""
        tv.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tv)
        NSLayoutConstraint.activate([
            tv.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 40),
            tv.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -40),
            tv.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 84),
            tv.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -30),
        ])
    }
}

final class CreditsViewController: BaseViewController {
    override init(_ title: String = GameState.shared.txt("الشكر والتقدير", "CREDITS")) { super.init(title) }
    required init?(coder: NSCoder) { fatalError() }
    override func viewDidLoad() {
        super.viewDidLoad()
        let v = UIStackView(); v.axis = .vertical; v.spacing = 16; v.alignment = .center; v.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(v)
        NSLayoutConstraint.activate([
            v.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            v.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
        for (t, s, c) in [
            ("SHADOW ESCAPE", 46, UIColor(red: 0.58, green: 0.9, blue: 1, alpha: 1)),
            (GameState.shared.txt("لعبة هروب منظور أول • 300 غرفة", "First-person escape • 300 rooms"), 24, .white),
            (GameState.shared.txt("التصميم والتطوير: ناصر بني ياسين", "Design & development: Nasser Bany Yaseen"), 22, .lightGray),
            ("جميع الحقوق محفوظة لـ ناصر بني ياسين © 2026", 21, UIColor(red: 1, green: 0.86, blue: 0.35, alpha: 1)),
            ("Native iOS • Swift • SceneKit", 18, .lightGray),
        ] {
            v.addArrangedSubview(makeLabel(t, size: CGFloat(s), color: c, weight: .bold))
        }
    }
}

final class DailyViewController: BaseViewController {
    override init(_ title: String = GameState.shared.txt("التحدي اليومي", "DAILY CHALLENGE")) { super.init(title) }
    required init?(coder: NSCoder) { fatalError() }
    override func viewDidLoad() {
        super.viewDidLoad()
        let d = Date()
        let cal = Calendar.current
        let seed = cal.component(.year, from: d) * 10000 + cal.component(.month, from: d) * 100 + cal.component(.day, from: d)
        let ch = seed % 6
        let lv = seed / 6 % 50 + 1
        let v = UIStackView(); v.axis = .vertical; v.spacing = 18; v.alignment = .center; v.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(v)
        NSLayoutConstraint.activate([v.centerXAnchor.constraint(equalTo: view.centerXAnchor), v.centerYAnchor.constraint(equalTo: view.centerYAnchor)])
        let name = GameState.shared.arabic ? chapterNamesAr[ch] : chapterNamesEn[ch]
        v.addArrangedSubview(makeLabel("\(name) • \(lv)", size: 42, color: UIColor(red: 0.58, green: 0.9, blue: 1, alpha: 1), weight: .bold))
        v.addArrangedSubview(makeLabel(GameState.shared.txt("مكافأة مضاعفة ×2", "Double reward ×2"), size: 26, color: UIColor(red: 1, green: 0.86, blue: 0.35, alpha: 1), weight: .bold))
        v.addArrangedSubview(makeButton(GameState.shared.txt("ابدأ", "START"), { [weak self] in
            GameState.shared.start(ch, lv, daily: true)
            self?.navigationController?.pushViewController(GameViewController(), animated: true)
        }, height: 70))
    }
}

final class WinViewController: BaseViewController {
    override init(_ title: String = GameState.shared.txt("هربت!", "ESCAPED!")) { super.init(title) }
    required init?(coder: NSCoder) { fatalError() }
    override func viewDidLoad() {
        super.viewDidLoad()
        let v = UIStackView(); v.axis = .vertical; v.spacing = 14; v.alignment = .center; v.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(v)
        NSLayoutConstraint.activate([v.centerXAnchor.constraint(equalTo: view.centerXAnchor), v.centerYAnchor.constraint(equalTo: view.centerYAnchor)])
        v.addArrangedSubview(makeLabel("🎉 \(GameState.shared.txt("هربت!", "ESCAPED!"))", size: 52, color: UIColor(red: 0.35, green: 1, blue: 0.55, alpha: 1), weight: .heavy))
        v.addArrangedSubview(makeLabel(String(repeating: "★", count: GameState.shared.lastStars), size: 38, color: UIColor(red: 1, green: 0.86, blue: 0.35, alpha: 1)))
        v.addArrangedSubview(makeLabel("\(GameState.shared.txt("المكافأة", "Reward")) +\(GameState.shared.lastReward) 💎", size: 25))
        v.addArrangedSubview(makeButton(GameState.shared.txt("التالي", "NEXT"), { [weak self] in
            let g = GameState.shared
            if g.level < 50 { g.start(g.chapter, g.level + 1) } else if g.chapter < 5 { g.start(g.chapter + 1, 1) }
            self?.navigationController?.setViewControllers([self!.navigationController!.viewControllers[0], ChapterViewController()], animated: true)
        }, height: 64))
        v.addArrangedSubview(makeButton(GameState.shared.txt("الفصول", "CHAPTERS"), { [weak self] in
            self?.navigationController?.setViewControllers([self!.navigationController!.viewControllers[0], ChapterViewController()], animated: true)
        }, height: 60))
    }
}

final class FailViewController: BaseViewController {
    override init(_ title: String = GameState.shared.txt("انتهى الوقت", "TIME UP")) { super.init(title) }
    required init?(coder: NSCoder) { fatalError() }
    override func viewDidLoad() {
        super.viewDidLoad()
        let v = UIStackView(); v.axis = .vertical; v.spacing = 16; v.alignment = .center; v.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(v)
        NSLayoutConstraint.activate([v.centerXAnchor.constraint(equalTo: view.centerXAnchor), v.centerYAnchor.constraint(equalTo: view.centerYAnchor)])
        v.addArrangedSubview(makeLabel("⏰ \(GameState.shared.txt("انتهى الوقت!", "TIME UP!"))", size: 50, color: UIColor(red: 1, green: 0.4, blue: 0.42, alpha: 1), weight: .heavy))
        v.addArrangedSubview(makeButton(GameState.shared.txt("إعادة المحاولة", "RETRY"), { [weak self] in
            GameState.shared.finished = false
            self?.navigationController?.pushViewController(GameViewController(), animated: true)
        }, height: 68))
        v.addArrangedSubview(makeButton(GameState.shared.txt("الفصول", "CHAPTERS"), { [weak self] in
            self?.navigationController?.setViewControllers([self!.navigationController!.viewControllers[0], ChapterViewController()], animated: true)
        }, height: 60))
    }
}
