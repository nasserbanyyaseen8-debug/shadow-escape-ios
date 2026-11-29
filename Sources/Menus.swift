import UIKit

extension UIViewController {
    func replaceTop(with vc: UIViewController, animated: Bool = false) {
        var stack = navigationController?.viewControllers ?? []
        if stack.isEmpty { stack = [MainMenuViewController()] }
        stack[stack.count - 1] = vc
        navigationController?.setViewControllers(stack, animated: animated)
    }

    func goHome() {
        let root = navigationController?.viewControllers.first ?? MainMenuViewController()
        navigationController?.setViewControllers([root, MainMenuViewController()], animated: true)
    }
}

class BaseViewController: UIViewController {
    private let titleText: String

    init(_ title: String) {
        titleText = title
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.deep
        Theme.background(in: view)
        navigationController?.isNavigationBarHidden = true
        setupHeader()
    }

    private func setupHeader() {
        let bar = makeCard()
        bar.translatesAutoresizingMaskIntoConstraints = false
        bar.layer.shadowOpacity = 0.25
        view.addSubview(bar)
        NSLayoutConstraint.activate([
            bar.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 22),
            bar.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -22),
            bar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
            bar.heightAnchor.constraint(equalToConstant: 56),
        ])
        let title = makeLabel(titleText, size: 23, color: Theme.mint, weight: .bold)
        title.translatesAutoresizingMaskIntoConstraints = false
        bar.addSubview(title)
        let gems = makeLabel("✦ \(GameState.shared.save.gems)", size: 21, color: Theme.gold, weight: .bold)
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
            }, height: 38, style: .secondary)
            back.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .bold)
            back.translatesAutoresizingMaskIntoConstraints = false
            bar.addSubview(back)
            NSLayoutConstraint.activate([
                back.centerXAnchor.constraint(equalTo: bar.centerXAnchor),
                back.centerYAnchor.constraint(equalTo: bar.centerYAnchor),
                back.widthAnchor.constraint(equalToConstant: 120),
            ])
        }
    }

    override var prefersStatusBarHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }
    override var shouldAutorotate: Bool { true }
}

// MARK: - Welcome

final class WelcomeViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.deep
        Theme.background(in: view)
        let card = makeCard()
        card.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(card)
        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            card.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            card.widthAnchor.constraint(equalToConstant: 720),
        ])
        let logo = makeLabel("SHADOW\nESCAPE", size: 56, color: Theme.mint, weight: .heavy)
        logo.textAlignment = .center
        let sub = makeLabel(GameState.shared.txt("غرف هروب منظور أول • 300 لغز", "First-person escape rooms • 300 puzzles"), size: 21, color: Theme.cream)
        sub.textAlignment = .center
        let start = makeButton(GameState.shared.txt("ابدأ اللعب", "START PLAYING"), { [weak self] in
            GameState.shared.save.seenIntro = true
            GameState.shared.save.save()
            self?.navigationController?.setViewControllers([MainMenuViewController()], animated: true)
        }, height: 64)
        let how = makeButton(GameState.shared.txt("كيفية اللعب", "HOW TO PLAY"), { [weak self] in
            self?.navigationController?.pushViewController(HowViewController(), animated: true)
        }, height: 54, style: .secondary)
        let stack = UIStackView(arrangedSubviews: [logo, sub, start, how])
        stack.axis = .vertical
        stack.spacing = 18
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 34),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -34),
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 34),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -34),
        ])
    }
    override var prefersStatusBarHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }
}

// MARK: - Main menu

final class MainMenuViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.deep
        Theme.background(in: view)
        navigationController?.isNavigationBarHidden = true

        let left = makeCard()
        let logo = makeLabel("SHADOW\nESCAPE", size: 52, color: Theme.mint, weight: .heavy)
        logo.textAlignment = .center
        let sub = makeLabel(GameState.shared.txt("غرف هروب منظور أول • ألغاز وأشياء مخفية", "First-person escape rooms • puzzles & hidden objects"), size: 18, color: Theme.cream)
        sub.textAlignment = .center
        let progress = makeLabel("\(GameState.shared.txt("المكتمل", "COMPLETED")) \(GameState.shared.save.completedCount())/300", size: 18, color: Theme.gold, weight: .bold)
        progress.textAlignment = .center
        let gems = makeLabel("✦ \(GameState.shared.save.gems)", size: 30, color: Theme.gold, weight: .bold)
        gems.textAlignment = .center
        let rights = makeLabel("All rights reserved by Nasser", size: 15, color: UIColor(white: 0.80, alpha: 1))
        rights.textAlignment = .center
        let info = UIStackView(arrangedSubviews: [logo, sub, gems, progress, rights])
        info.axis = .vertical
        info.spacing = 16
        info.translatesAutoresizingMaskIntoConstraints = false
        left.addSubview(info)

        let right = UIStackView()
        right.axis = .vertical
        right.spacing = 10
        right.addArrangedSubview(makeButton(GameState.shared.txt("اللعب", "PLAY"), { [weak self] in
            self?.navigationController?.pushViewController(ChapterViewController(), animated: true)
        }, height: 64))
        right.addArrangedSubview(makeButton(GameState.shared.txt("التحدي اليومي", "DAILY CHALLENGE"), { [weak self] in
            self?.navigationController?.pushViewController(DailyViewController(), animated: true)
        }, height: 56, style: .secondary))
        right.addArrangedSubview(makeButton(GameState.shared.txt("المتجر والشحن", "SHOP / TOP-UP"), { [weak self] in
            self?.navigationController?.pushViewController(ShopViewController(), animated: true)
        }, height: 56, style: .secondary))
        right.addArrangedSubview(makeButton(GameState.shared.txt("الإعدادات", "SETTINGS"), { [weak self] in
            self?.navigationController?.pushViewController(SettingsViewController(), animated: true)
        }, height: 56, style: .secondary))
        right.addArrangedSubview(makeButton(GameState.shared.txt("كيفية اللعب", "HOW TO PLAY"), { [weak self] in
            self?.navigationController?.pushViewController(HowViewController(), animated: true)
        }, height: 56, style: .secondary))
        right.addArrangedSubview(makeButton(GameState.shared.txt("الشكر والتقدير", "CREDITS"), { [weak self] in
            self?.navigationController?.pushViewController(CreditsViewController(), animated: true)
        }, height: 56, style: .secondary))

        left.translatesAutoresizingMaskIntoConstraints = false
        right.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(left)
        view.addSubview(right)
        NSLayoutConstraint.activate([
            left.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 42),
            left.trailingAnchor.constraint(equalTo: view.centerXAnchor, constant: -34),
            left.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 38),
            left.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -38),
            info.centerXAnchor.constraint(equalTo: left.centerXAnchor),
            info.centerYAnchor.constraint(equalTo: left.centerYAnchor),
            info.leadingAnchor.constraint(greaterThanOrEqualTo: left.leadingAnchor, constant: 20),
            info.trailingAnchor.constraint(lessThanOrEqualTo: left.trailingAnchor, constant: -20),
            right.leadingAnchor.constraint(equalTo: view.centerXAnchor, constant: 34),
            right.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -42),
            right.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
    }
    override var prefersStatusBarHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }
}

// MARK: - Chapters

final class ChapterViewController: BaseViewController {
    init() { super.init(GameState.shared.txt("الفصول الستة", "SIX CHAPTERS")) }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        let scroll = UIScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)
        NSLayoutConstraint.activate([
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 26),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -26),
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 80),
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
        for rowStart in stride(from: 0, to: 6, by: 3) {
            let row = UIStackView()
            row.axis = .horizontal
            row.distribution = .fillEqually
            row.spacing = 16
            for ch in rowStart..<min(rowStart + 3, 6) {
                row.addArrangedSubview(chapterCard(ch))
            }
            grid.addArrangedSubview(row)
        }
    }

    private func chapterCard(_ ch: Int) -> UIView {
        let card = makeCard()
        let open = GameState.shared.save.chapterOpen(ch)
        var done = 0
        for lv in 1...50 where GameState.shared.save.isDone(ch, lv) { done += 1 }
        let name = GameState.shared.arabic ? chapterNamesAr[ch] : chapterNamesEn[ch]
        let desc = GameState.shared.arabic ? chapterDescAr[ch] : chapterDescEn[ch]
        let title = makeLabel("\(open ? "" : "🔒 ") \(name)", size: 25, color: Theme.mint, weight: .bold)
        let sub = makeLabel(desc, size: 15, color: Theme.cream)
        let count = makeLabel("\(done) / 50", size: 20, color: Theme.gold, weight: .bold)
        let bar = UIView()
        bar.backgroundColor = UIColor.black.withAlphaComponent(0.35)
        bar.layer.cornerRadius = 5
        bar.heightAnchor.constraint(equalToConstant: 10).isActive = true
        let fill = UIView()
        fill.backgroundColor = Theme.mint
        fill.layer.cornerRadius = 5
        bar.addSubview(fill)
        fill.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            fill.leadingAnchor.constraint(equalTo: bar.leadingAnchor),
            fill.topAnchor.constraint(equalTo: bar.topAnchor),
            fill.bottomAnchor.constraint(equalTo: bar.bottomAnchor),
            fill.widthAnchor.constraint(equalTo: bar.widthAnchor, multiplier: max(0.001, CGFloat(done) / 50.0)),
        ])
        let play = makeButton(open ? GameState.shared.txt("ادخل", "ENTER") : GameState.shared.txt("مغلق", "LOCKED"), { [weak self] in
            guard open else { return }
            GameState.shared.chapter = ch
            self?.navigationController?.pushViewController(LevelViewController(ch), animated: true)
        }, height: 46, style: open ? .primary : .secondary)
        play.isEnabled = open
        let stack = UIStackView(arrangedSubviews: [title, sub, bar, count, play])
        stack.axis = .vertical
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 18),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -18),
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 18),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -18),
        ])
        return card
    }
}

// MARK: - Levels

final class LevelViewController: BaseViewController {
    let ch: Int
    init(_ chapter: Int) {
        ch = chapter
        let name = GameState.shared.arabic ? chapterNamesAr[chapter] : chapterNamesEn[chapter]
        super.init("\(GameState.shared.txt("المستويات", "LEVELS")) • \(name)")
    }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        let scroll = UIScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)
        NSLayoutConstraint.activate([
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 26),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -26),
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 80),
            scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -24),
        ])
        let grid = UIStackView()
        grid.axis = .vertical
        grid.spacing = 9
        grid.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(grid)
        NSLayoutConstraint.activate([
            grid.leadingAnchor.constraint(equalTo: scroll.leadingAnchor),
            grid.trailingAnchor.constraint(equalTo: scroll.trailingAnchor),
            grid.topAnchor.constraint(equalTo: scroll.topAnchor),
            grid.bottomAnchor.constraint(equalTo: scroll.bottomAnchor),
            grid.widthAnchor.constraint(equalTo: scroll.widthAnchor),
        ])
        for rowStart in stride(from: 1, to: 51, by: 10) {
            let row = UIStackView()
            row.axis = .horizontal
            row.distribution = .fillEqually
            row.spacing = 8
            for lv in rowStart..<min(rowStart + 10, 51) {
                let open = GameState.shared.save.levelOpen(ch, lv)
                let stars = GameState.shared.save.starCount(ch, lv)
                let mark = stars > 0 ? String(repeating: "★", count: stars) : (open ? "•" : "🔒")
                let b = makeButton("\(lv)\n\(mark)", { [weak self] in
                    guard open, let self = self else { return }
                    GameState.shared.start(self.ch, lv)
                    self.navigationController?.pushViewController(GameViewController(), animated: true)
                }, height: 72, style: open ? .primary : .secondary)
                b.isEnabled = open
                b.titleLabel?.font = UIFont.systemFont(ofSize: 17, weight: .bold)
                row.addArrangedSubview(b)
            }
            grid.addArrangedSubview(row)
        }
    }
}

// MARK: - Shop

final class ShopViewController: BaseViewController {
    override init(_ title: String = GameState.shared.txt("المتجر والشحن", "SHOP / TOP-UP")) { super.init(title) }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        let left = UIScrollView()
        let right = UIScrollView()
        left.translatesAutoresizingMaskIntoConstraints = false
        right.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(left)
        view.addSubview(right)
        NSLayoutConstraint.activate([
            left.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 26),
            left.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.48),
            left.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 80),
            left.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -24),
            right.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -26),
            right.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.48),
            right.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 80),
            right.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -24),
        ])
        let l = UIStackView()
        l.axis = .vertical
        l.spacing = 9
        l.translatesAutoresizingMaskIntoConstraints = false
        left.addSubview(l)
        NSLayoutConstraint.activate([
            l.leadingAnchor.constraint(equalTo: left.leadingAnchor),
            l.trailingAnchor.constraint(equalTo: left.trailingAnchor),
            l.topAnchor.constraint(equalTo: left.topAnchor),
            l.bottomAnchor.constraint(equalTo: left.bottomAnchor),
            l.widthAnchor.constraint(equalTo: left.widthAnchor),
        ])
        l.addArrangedSubview(makeLabel(GameState.shared.txt("شحن الجواهر", "GEM TOP-UP"), size: 24, color: Theme.gold, weight: .bold))
        for p in gemProducts {
            let name = GameState.shared.arabic ? p.ar : p.en
            let price = StoreManager.shared.price(for: p.id, fallback: p.fallbackPrice)
            l.addArrangedSubview(makeButton("\(name)  •  \(price)  →  ✦ \(p.gems)", { [weak self] in
                self?.buyGem(p)
            }, height: 54))
        }
        l.addArrangedSubview(makeLabel(GameState.shared.txt("ميزات اللعبة", "FEATURES"), size: 24, color: Theme.mint, weight: .bold))
        for f in featureProducts {
            let owned = GameState.shared.save.owns(f.id)
            let name = GameState.shared.arabic ? f.ar : f.en
            let desc = GameState.shared.arabic ? f.descAr : f.descEn
            let price = StoreManager.shared.price(for: f.id, fallback: f.fallbackPrice)
            let b = makeButton("\(owned ? "✔ " : "")\(name)  •  \(price)\n\(desc)", { [weak self] in
                self?.buyFeature(f)
            }, height: 62, style: owned ? .secondary : .primary)
            b.isEnabled = !owned
            l.addArrangedSubview(b)
        }

        let r = UIStackView()
        r.axis = .vertical
        r.spacing = 9
        r.translatesAutoresizingMaskIntoConstraints = false
        right.addSubview(r)
        NSLayoutConstraint.activate([
            r.leadingAnchor.constraint(equalTo: right.leadingAnchor),
            r.trailingAnchor.constraint(equalTo: right.trailingAnchor),
            r.topAnchor.constraint(equalTo: right.topAnchor),
            r.bottomAnchor.constraint(equalTo: right.bottomAnchor),
            r.widthAnchor.constraint(equalTo: right.widthAnchor),
        ])
        r.addArrangedSubview(makeLabel(GameState.shared.txt("أشياء بالجواهر", "ITEMS FOR GEMS"), size: 24, color: Theme.mint, weight: .bold))
        let items: [(String, String, Int)] = [
            ("hint", GameState.shared.txt("تلميح", "Hint"), 30),
            ("skip", GameState.shared.txt("تخطي غرفة", "Skip room"), 90),
            ("time", GameState.shared.txt("+60 ثانية", "+60 seconds"), 45),
            ("map", GameState.shared.txt("خريطة", "Map"), 60),
        ]
        for item in items {
            r.addArrangedSubview(makeButton("\(item.1)  •  ✦ \(item.2)  •  ×\(GameState.shared.save.item(item.0))", { [weak self] in
                _ = GameState.shared.save.buyItem(item.0, cost: item.2)
                Sound.shared.play("gem")
                self?.replaceTop(with: ShopViewController())
            }, height: 54, style: .secondary))
        }
        let demo = GameState.shared.save.demoPayments
        r.addArrangedSubview(makeButton("\(GameState.shared.txt("الدفع التجريبي", "Demo payments")): \(demo ? "ON" : "StoreKit")", { [weak self] in
            GameState.shared.save.demoPayments = !GameState.shared.save.demoPayments
            GameState.shared.save.save()
            self?.replaceTop(with: ShopViewController())
        }, height: 52, style: .secondary))
        r.addArrangedSubview(makeLabel(GameState.shared.txt("الدفع التجريبي للاختبار؛ شغّل StoreKit بعد إنشاء المنتجات في App Store Connect.", "Demo mode is for testing. Turn on StoreKit after creating products in App Store Connect."), size: 14, color: Theme.cream))
    }

    private func buyGem(_ p: GemProduct) {
        if GameState.shared.save.demoPayments {
            GameState.shared.save.addGems(p.gems)
            Sound.shared.play("gem")
            replaceTop(with: ShopViewController())
            return
        }
        Task { @MainActor in
            let ok = await StoreManager.shared.purchase(p.id)
            if ok {
                GameState.shared.save.addGems(p.gems)
                Sound.shared.play("gem")
                self.replaceTop(with: ShopViewController())
            } else {
                self.alert(GameState.shared.txt("فشل الشراء أو أُلغي", "Purchase failed or cancelled"))
            }
        }
    }

    private func buyFeature(_ f: FeatureProduct) {
        if GameState.shared.save.demoPayments {
            GameState.shared.save.grant(f.id)
            Sound.shared.play("gem")
            replaceTop(with: ShopViewController())
            return
        }
        Task { @MainActor in
            let ok = await StoreManager.shared.purchase(f.id)
            if ok {
                GameState.shared.save.grant(f.id)
                Sound.shared.play("gem")
                self.replaceTop(with: ShopViewController())
            } else {
                self.alert(GameState.shared.txt("فشل الشراء أو أُلغي", "Purchase failed or cancelled"))
            }
        }
    }

    private func alert(_ text: String) {
        let ac = UIAlertController(title: text, message: nil, preferredStyle: .alert)
        ac.addAction(UIAlertAction(title: "OK", style: .default))
        present(ac, animated: true)
    }
}

// MARK: - Settings / info screens

final class SettingsViewController: BaseViewController {
    override init(_ title: String = GameState.shared.txt("الإعدادات", "SETTINGS")) { super.init(title) }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        let v = UIStackView()
        v.axis = .vertical
        v.spacing = 12
        v.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(v)
        NSLayoutConstraint.activate([
            v.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            v.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            v.widthAnchor.constraint(equalToConstant: 620),
        ])
        v.addArrangedSubview(makeButton("\(GameState.shared.txt("اللغة", "Language")): \(GameState.shared.arabic ? "العربية" : "English")", { [weak self] in
            GameState.shared.save.arabic = !GameState.shared.save.arabic
            GameState.shared.save.save()
            self?.replaceTop(with: SettingsViewController())
        }, style: .secondary))
        v.addArrangedSubview(makeButton("\(GameState.shared.txt("الموسيقى", "Music")): \(GameState.shared.save.music ? "ON" : "OFF")", { [weak self] in
            GameState.shared.save.music = !GameState.shared.save.music
            GameState.shared.save.save()
            Sound.shared.apply()
            self?.replaceTop(with: SettingsViewController())
        }, style: .secondary))
        v.addArrangedSubview(makeButton("\(GameState.shared.txt("المؤثرات", "SFX")): \(GameState.shared.save.sfx ? "ON" : "OFF")", { [weak self] in
            GameState.shared.save.sfx = !GameState.shared.save.sfx
            GameState.shared.save.save()
            self?.replaceTop(with: SettingsViewController())
        }, style: .secondary))
        v.addArrangedSubview(makeButton("\(GameState.shared.txt("الحساسية", "Look sensitivity")): \(String(format: "%.1f", GameState.shared.save.sensitivity))", { [weak self] in
            let s = GameState.shared.save.sensitivity
            GameState.shared.save.sensitivity = s < 1.0 ? 1.0 : (s < 1.3 ? 1.3 : 0.7)
            GameState.shared.save.save()
            self?.replaceTop(with: SettingsViewController())
        }, style: .secondary))
        v.addArrangedSubview(makeButton(GameState.shared.txt("مسح التقدم", "RESET PROGRESS"), { [weak self] in
            GameState.shared.save.reset()
            Sound.shared.apply()
            self?.replaceTop(with: SettingsViewController())
        }, style: .danger))
    }
}

final class HowViewController: BaseViewController {
    override init(_ title: String = GameState.shared.txt("كيفية اللعب", "HOW TO PLAY")) { super.init(title) }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        let card = makeCard()
        let tv = UITextView()
        tv.isEditable = false
        tv.backgroundColor = .clear
        tv.textColor = Theme.cream
        tv.font = UIFont.systemFont(ofSize: 17)
        tv.text = GameState.shared.arabic ? """
١) العصا اليسرى: حرّك. اسحب النصف الأيمن: انظر حولك.
٢) زر تفاعل أو الضغط في المنتصف: استخدم الشيء الذي تنظر إليه.
٣) اجمع المفتاح وافتح الباب قبل انتهاء الوقت.
٤) المفاتيح: اضغطها حتى تتطابق مع التلميح.
٥) الرقمي: اكتب الرمز واضغط OK.
٦) الصناديق: انقل كل صندوق إلى الطبق الذي يحمل رقمه.
٧) المرايا: دوّرها حتى يتحول الشعاع إلى أخضر.
٨) الذاكرة: تذكّر ترتيب الأضواء ثم أعده.
٩) صمامات، أسلاك، رموز وخزنة: ألغاز إضافية.
١٠) التلميح يكلف عنصر تلميح أو ٣٠ جوهرة.
""" : """
1) Left stick moves. Drag the right half to look around.
2) INTERACT or tap the centre uses what you are looking at.
3) Find the key and open the door before time runs out.
4) Switches: match the pattern in the hint.
5) Keypad: type the code and press OK.
6) Crates: move each crate onto its numbered plate.
7) Mirrors: rotate them until the beam turns green.
8) Memory: watch the light order, then repeat it.
9) Valves, wires, symbols and safe dials appear in later rooms.
10) Hints cost a hint item or 30 gems.
"""
        tv.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(tv)
        card.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(card)
        NSLayoutConstraint.activate([
            card.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 40),
            card.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -40),
            card.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 84),
            card.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -30),
            tv.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 24),
            tv.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -24),
            tv.topAnchor.constraint(equalTo: card.topAnchor, constant: 24),
            tv.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -24),
        ])
    }
}

final class CreditsViewController: BaseViewController {
    override init(_ title: String = GameState.shared.txt("الشكر والتقدير", "CREDITS")) { super.init(title) }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        let v = UIStackView()
        v.axis = .vertical
        v.spacing = 16
        v.alignment = .center
        v.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(v)
        NSLayoutConstraint.activate([
            v.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            v.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
        let entries: [(String, CGFloat, UIColor)] = [
            ("SHADOW ESCAPE", 46, Theme.mint),
            (GameState.shared.txt("لعبة هروب منظور أول • 300 غرفة", "First-person escape • 300 rooms"), 23, Theme.cream),
            ("Designed & developed by Nasser", 22, Theme.cream),
            ("All rights reserved by Nasser", 22, Theme.gold),
            ("Native iOS • Swift • SceneKit • StoreKit 2", 17, Theme.cream),
        ]
        for entry in entries {
            v.addArrangedSubview(makeLabel(entry.0, size: entry.1, color: entry.2, weight: .bold))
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
        let card = makeCard()
        let v = UIStackView()
        v.axis = .vertical
        v.spacing = 16
        v.alignment = .center
        v.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(v)
        let name = GameState.shared.arabic ? chapterNamesAr[ch] : chapterNamesEn[ch]
        v.addArrangedSubview(makeLabel("\(name)  •  \(lv)", size: 40, color: Theme.mint, weight: .bold))
        v.addArrangedSubview(makeLabel(GameState.shared.txt("مكافأة مضاعفة ×2", "Double reward ×2"), size: 24, color: Theme.gold, weight: .bold))
        v.addArrangedSubview(makeButton(GameState.shared.txt("ابدأ", "START"), { [weak self] in
            GameState.shared.start(ch, lv, daily: true)
            self?.navigationController?.pushViewController(GameViewController(), animated: true)
        }, height: 68))
        card.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(card)
        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            card.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            card.widthAnchor.constraint(equalToConstant: 620),
            v.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 30),
            v.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -30),
            v.topAnchor.constraint(equalTo: card.topAnchor, constant: 30),
            v.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -30),
        ])
    }
}

// MARK: - Results

final class WinViewController: BaseViewController {
    override init(_ title: String = GameState.shared.txt("هربت!", "ESCAPED!")) { super.init(title) }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        let card = makeCard()
        let v = UIStackView()
        v.axis = .vertical
        v.spacing = 14
        v.alignment = .center
        v.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(v)
        v.addArrangedSubview(makeLabel("🎉 \(GameState.shared.txt("هربت!", "ESCAPED!"))", size: 48, color: Theme.mint, weight: .heavy))
        v.addArrangedSubview(makeLabel(String(repeating: "★", count: GameState.shared.lastStars), size: 36, color: Theme.gold))
        v.addArrangedSubview(makeLabel("\(GameState.shared.txt("المكافأة", "Reward")) +\(GameState.shared.lastReward) ✦", size: 24, color: Theme.cream))
        v.addArrangedSubview(makeButton(GameState.shared.txt("الفصول", "CHAPTERS"), { [weak self] in
            guard let self = self else { return }
            let root = self.navigationController?.viewControllers.first ?? MainMenuViewController()
            self.navigationController?.setViewControllers([root, ChapterViewController()], animated: true)
        }, height: 62))
        card.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(card)
        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            card.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            card.widthAnchor.constraint(equalToConstant: 580),
            v.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 28),
            v.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -28),
            v.topAnchor.constraint(equalTo: card.topAnchor, constant: 28),
            v.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -28),
        ])
    }
}

final class FailViewController: BaseViewController {
    override init(_ title: String = GameState.shared.txt("انتهى الوقت", "TIME UP")) { super.init(title) }
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        let card = makeCard()
        let v = UIStackView()
        v.axis = .vertical
        v.spacing = 16
        v.alignment = .center
        v.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(v)
        v.addArrangedSubview(makeLabel("⏰ \(GameState.shared.txt("انتهى الوقت!", "TIME UP!"))", size: 46, color: UIColor(red: 1, green: 0.45, blue: 0.45, alpha: 1), weight: .heavy))
        v.addArrangedSubview(makeButton(GameState.shared.txt("إعادة المحاولة", "RETRY"), { [weak self] in
            GameState.shared.finished = false
            self?.navigationController?.pushViewController(GameViewController(), animated: true)
        }, height: 64))
        v.addArrangedSubview(makeButton(GameState.shared.txt("الفصول", "CHAPTERS"), { [weak self] in
            guard let self = self else { return }
            let root = self.navigationController?.viewControllers.first ?? MainMenuViewController()
            self.navigationController?.setViewControllers([root, ChapterViewController()], animated: true)
        }, height: 58, style: .secondary))
        card.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(card)
        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            card.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            card.widthAnchor.constraint(equalToConstant: 580),
            v.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 28),
            v.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -28),
            v.topAnchor.constraint(equalTo: card.topAnchor, constant: 28),
            v.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -28),
        ])
    }
}
