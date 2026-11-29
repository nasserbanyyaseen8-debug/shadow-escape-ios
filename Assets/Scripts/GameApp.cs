using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.UI;

namespace DreamEscape
{
    public class GameApp : MonoBehaviour
    {
        public static GameApp Instance;

        private Canvas canvas;
        private RectTransform screenRoot;
        private GameplayController gameplay;

        private void Awake()
        {
            Instance = this;
            canvas = FindObjectOfType<Canvas>();
            if (canvas == null)
            {
                GameObject go = new GameObject("Canvas", typeof(Canvas));
                canvas = go.GetComponent<Canvas>();
                canvas.renderMode = RenderMode.ScreenSpaceOverlay;
            }
            NextScreen();
        }

        private void Start()
        {
            AudioController.Apply();
            if (!SaveManager.Data.seenIntro) ShowWelcome();
            else ShowMainMenu();
        }

        private RectTransform NextScreen()
        {
            if (screenRoot != null) Destroy(screenRoot.gameObject);
            if (gameplay != null)
            {
                Destroy(gameplay.gameObject);
                gameplay = null;
            }
            screenRoot = Ui.Stretch("Screen", canvas.transform);
            return screenRoot;
        }

        private void CardBody(RectTransform card, string title, string sub, string count, int ch, Action open)
        {
            Ui.Label(card, title, 26, Theme.Mint, new Vector2(0, 112), new Vector2(460, 50),
                TextAnchor.MiddleCenter, FontStyle.Bold);
            Ui.Label(card, sub, 16, Theme.Cream, new Vector2(0, 18), new Vector2(430, 44));
            Ui.Label(card, count, 20, Theme.Gold, new Vector2(0, -22), new Vector2(200, 40));
            Ui.Button(card, GameState.Txt("ادخل", "ENTER"), new Vector2(0, -78), new Vector2(220, 54), open,
                Theme.Mint, Theme.Deep, 21);
        }

        private static RectTransform LayoutCard(Transform parent, Vector2 size)
        {
            RectTransform rt = Ui.Rect("Card", parent, Vector2.zero, size);
            Image img = rt.gameObject.AddComponent<Image>();
            img.color = Theme.Panel;
            Outline outline = rt.gameObject.AddComponent<Outline>();
            outline.effectColor = Theme.Line;
            outline.effectDistance = new Vector2(2, -2);
            LayoutElement le = rt.gameObject.AddComponent<LayoutElement>();
            le.preferredWidth = size.x;
            le.preferredHeight = size.y;
            le.minWidth = size.x;
            le.minHeight = size.y;
            return rt;
        }

        public void ShowWelcome()
        {
            RectTransform root = NextScreen();
            Ui.Background(root);
            Image card = Ui.Panel(root, "Card", Theme.Panel, Vector2.zero, new Vector2(760, 560));
            Ui.Label(card.transform, "DREAM\nESCAPE", 58, Theme.Mint, new Vector2(0, 150), new Vector2(660, 180),
                TextAnchor.MiddleCenter, FontStyle.Bold);
            Ui.Label(card.transform,
                GameState.Txt("غرف ألغاز باللمس • 300 مرحلة", "Point-and-click puzzle rooms • 300 levels"),
                22, Theme.Cream, new Vector2(0, 45), new Vector2(680, 54));
            Ui.Button(card.transform, GameState.Txt("ابدأ اللعب", "START PLAYING"), new Vector2(0, -45),
                new Vector2(420, 70), delegate
                {
                    SaveManager.Data.seenIntro = true;
                    SaveManager.Save();
                    ShowMainMenu();
                });
            Ui.SecondaryButton(card.transform, GameState.Txt("كيفية اللعب", "HOW TO PLAY"),
                new Vector2(0, -140), new Vector2(320, 58), ShowHow, 20);
        }

        public void ShowMainMenu()
        {
            RectTransform root = NextScreen();
            Ui.Background(root);
            Image left = Ui.Panel(root, "Brand", Theme.Panel, new Vector2(-470, 0), new Vector2(800, 860));
            Ui.Label(left.transform, "DREAM\nESCAPE", 56, Theme.Mint, new Vector2(0, 250), new Vector2(720, 190),
                TextAnchor.MiddleCenter, FontStyle.Bold);
            Ui.Label(left.transform, GameState.Txt("اجمع • ادمج • افتح الباب", "Collect • Combine • Open the door"),
                20, Theme.Cream, new Vector2(0, 120), new Vector2(720, 50));
            Ui.Label(left.transform, "✦ " + SaveManager.Data.gems, 34, Theme.Gold, new Vector2(0, 35), new Vector2(400, 60),
                TextAnchor.MiddleCenter, FontStyle.Bold);
            Ui.Label(left.transform,
                GameState.Txt("المكتمل", "COMPLETED") + " " + SaveManager.Data.CompletedCount() + "/300",
                20, Theme.Cream, new Vector2(0, -35), new Vector2(500, 50));
            Ui.Label(left.transform, "All rights reserved by Nasser", 15, Theme.Cream,
                new Vector2(0, -330), new Vector2(700, 40));

            float y = 320;
            Ui.Button(root, GameState.Txt("اللعب", "PLAY"), new Vector2(460, y), new Vector2(620, 76), ShowChapters, 28);
            y -= 92;
            Ui.SecondaryButton(root, GameState.Txt("التحدي اليومي", "DAILY CHALLENGE"), new Vector2(460, y), new Vector2(620, 66), ShowDaily, 23);
            y -= 82;
            Ui.SecondaryButton(root, GameState.Txt("المتجر والشحن", "SHOP / TOP-UP"), new Vector2(460, y), new Vector2(620, 66), ShowShop, 23);
            y -= 82;
            Ui.SecondaryButton(root, GameState.Txt("الإعدادات", "SETTINGS"), new Vector2(460, y), new Vector2(620, 66), ShowSettings, 23);
            y -= 82;
            Ui.SecondaryButton(root, GameState.Txt("كيفية اللعب", "HOW TO PLAY"), new Vector2(460, y), new Vector2(620, 66), ShowHow, 23);
            y -= 82;
            Ui.SecondaryButton(root, GameState.Txt("الشكر والتقدير", "CREDITS"), new Vector2(460, y), new Vector2(620, 66), ShowCredits, 23);
        }

        public void ShowChapters()
        {
            RectTransform root = NextScreen();
            Ui.Background(root);
            Ui.Label(root, GameState.Txt("الفصول الستة", "SIX CHAPTERS"), 34, Theme.Mint,
                new Vector2(0, 470), new Vector2(900, 60), TextAnchor.MiddleCenter, FontStyle.Bold);
            Ui.SecondaryButton(root, GameState.Txt("رجوع", "Back"), new Vector2(-840, 470), new Vector2(160, 52), ShowMainMenu, 20);

            ScrollRect scroll = Ui.Scroll(root, "Chapters", new Vector2(0, 30), new Vector2(1700, 800),
                3, new Vector2(540, 330), new Vector2(20, 20));
            for (int ch = 0; ch < 6; ch++)
            {
                int c = ch;
                RectTransform card = LayoutCard(scroll.content, new Vector2(540, 330));
                int done = 0;
                for (int lv = 1; lv <= 50; lv++) if (SaveManager.Data.IsDone(ch, lv)) done++;
                bool open = SaveManager.Data.ChapterOpen(ch);
                CardBody(card, (open ? "" : "🔒 ") + LevelData.ChapterName(ch),
                    LevelData.ChapterDesc(ch), done + " / 50", ch, delegate
                    {
                        if (open) ShowLevels(c);
                    });
            }
        }

        public void ShowLevels(int ch)
        {
            RectTransform root = NextScreen();
            Ui.Background(root);
            Ui.Label(root, GameState.Txt("المستويات", "LEVELS") + " • " + LevelData.ChapterName(ch),
                32, Theme.Mint, new Vector2(0, 470), new Vector2(1100, 60), TextAnchor.MiddleCenter, FontStyle.Bold);
            Ui.SecondaryButton(root, GameState.Txt("رجوع", "Back"), new Vector2(-840, 470), new Vector2(160, 52), ShowChapters, 20);

            ScrollRect scroll = Ui.Scroll(root, "Levels", new Vector2(0, 10), new Vector2(1780, 800),
                10, new Vector2(150, 92), new Vector2(10, 10));
            for (int lv = 1; lv <= 50; lv++)
            {
                int l = lv;
                bool open = SaveManager.Data.LevelOpen(ch, lv);
                int stars = SaveManager.Data.Stars(ch, lv);
                string mark = stars > 0 ? new string('★', stars) : (open ? "•" : "🔒");
                Button b = Ui.Button(scroll.content, lv + "\n" + mark, Vector2.zero, new Vector2(150, 92),
                    delegate { if (open) StartLevel(ch, l); },
                    open ? Theme.Mint : Theme.PanelLight,
                    open ? Theme.Deep : Theme.Cream, 22);
                LayoutElement le = b.gameObject.AddComponent<LayoutElement>();
                le.preferredWidth = 150;
                le.preferredHeight = 92;
                b.interactable = open;
            }
        }

        public void ShowShop()
        {
            RectTransform root = NextScreen();
            Ui.Background(root);
            Ui.Label(root, GameState.Txt("المتجر والشحن", "SHOP / TOP-UP"), 34, Theme.Mint,
                new Vector2(0, 470), new Vector2(900, 60), TextAnchor.MiddleCenter, FontStyle.Bold);
            Ui.Label(root, "✦ " + SaveManager.Data.gems, 26, Theme.Gold, new Vector2(760, 470), new Vector2(260, 50));
            Ui.SecondaryButton(root, GameState.Txt("رجوع", "Back"), new Vector2(-840, 470), new Vector2(160, 52), ShowMainMenu, 20);

            ScrollRect left = Ui.Scroll(root, "Products", new Vector2(-445, 0), new Vector2(850, 790),
                1, new Vector2(790, 96), new Vector2(0, 10));
            Ui.Label(left.content, GameState.Txt("شحن الجواهر", "GEM TOP-UP"), 25, Theme.Gold,
                new Vector2(0, -30), new Vector2(760, 50), TextAnchor.MiddleLeft, FontStyle.Bold);
            for (int i = 0; i < Products.Gems.Count; i++)
            {
                GemProduct p = Products.Gems[i];
                string title = (GameState.Arabic ? p.Ar : p.En) + " • " + Products.Price(p.Id, p.Fallback) + " → ✦ " + p.Gems;
                Button b = Ui.Button(left.content, title, Vector2.zero, new Vector2(790, 80),
                    delegate { BuyGem(p); }, Theme.Mint, Theme.Deep, 20);
                LayoutElement le = b.gameObject.AddComponent<LayoutElement>();
                le.preferredWidth = 790;
                le.preferredHeight = 80;
            }
            Ui.Label(left.content, GameState.Txt("ميزات اللعبة", "FEATURES"), 25, Theme.Mint,
                new Vector2(0, -30), new Vector2(760, 50), TextAnchor.MiddleLeft, FontStyle.Bold);
            for (int i = 0; i < Products.Features.Count; i++)
            {
                FeatureProduct p = Products.Features[i];
                bool owned = SaveManager.Data.Owns(p.Id);
                string title = (owned ? "✔ " : "") + (GameState.Arabic ? p.Ar : p.En) + " • " +
                               Products.Price(p.Id, p.Fallback);
                Button b = Ui.Button(left.content, title, Vector2.zero, new Vector2(790, 88),
                    delegate { if (!owned) BuyFeature(p); },
                    owned ? Theme.PanelLight : Theme.Mint,
                    owned ? Theme.Cream : Theme.Deep, 19);
                LayoutElement le = b.gameObject.AddComponent<LayoutElement>();
                le.preferredWidth = 790;
                le.preferredHeight = 88;
                b.interactable = !owned;
            }

            RectTransform right = Ui.Panel(root, "ItemShop", Theme.Panel, new Vector2(445, 0), new Vector2(850, 790)).rectTransform;
            Ui.Label(right, GameState.Txt("أشياء بالجواهر", "ITEMS FOR GEMS"), 25, Theme.Mint,
                new Vector2(0, 340), new Vector2(760, 50));
            BuyItemRow(right, 240, "hint", GameState.Txt("تلميح", "Hint"), 30);
            BuyItemRow(right, 140, "skip", GameState.Txt("تخطي غرفة", "Skip room"), 90);
            BuyItemRow(right, 40, "time", GameState.Txt("+60 ثانية", "+60 seconds"), 45);
            BuyItemRow(right, -60, "map", GameState.Txt("خريطة", "Map"), 60);
            Ui.SecondaryButton(right, GameState.Txt("الدفع التجريبي", "Demo payments") + ": " +
                (SaveManager.Data.demoPayments ? "ON" : "StoreKit"), new Vector2(0, -180), new Vector2(700, 58),
                delegate
                {
                    SaveManager.Data.demoPayments = !SaveManager.Data.demoPayments;
                    SaveManager.Save();
                    ShowShop();
                }, 20);
            Ui.Label(right, GameState.Txt("الدفع التجريبي للاختبار؛ شغّل StoreKit بعد إنشاء المنتجات.",
                "Demo mode for testing. Enable StoreKit after products exist."), 15, Theme.Cream,
                new Vector2(0, -250), new Vector2(760, 70));
        }

        private void BuyItemRow(Transform parent, float y, string id, string title, int cost)
        {
            Ui.SecondaryButton(parent, title + " • ✦ " + cost + " • ×" + SaveManager.Data.Item(id),
                new Vector2(0, y), new Vector2(740, 70), delegate
                {
                    if (SaveManager.Data.BuyItem(id, cost))
                    {
                        AudioController.Play("pickup");
                        ShowShop();
                    }
                }, 20);
        }

        private void BuyGem(GemProduct p)
        {
            if (SaveManager.Data.demoPayments)
            {
                SaveManager.Data.AddGems(p.Gems);
                AudioController.Play("pickup");
                ShowShop();
                return;
            }
            if (StoreController.Instance == null)
            {
                AudioController.Play("fail");
                return;
            }
            StoreController.Instance.Buy(p.Id, ok =>
            {
                if (ok)
                {
                    SaveManager.Data.AddGems(p.Gems);
                    AudioController.Play("pickup");
                    ShowShop();
                }
                else AudioController.Play("fail");
            });
        }

        private void BuyFeature(FeatureProduct p)
        {
            if (SaveManager.Data.demoPayments)
            {
                SaveManager.Data.Grant(p.Id);
                AudioController.Play("pickup");
                ShowShop();
                return;
            }
            if (StoreController.Instance == null)
            {
                AudioController.Play("fail");
                return;
            }
            StoreController.Instance.Buy(p.Id, ok =>
            {
                if (ok)
                {
                    SaveManager.Data.Grant(p.Id);
                    AudioController.Play("pickup");
                    ShowShop();
                }
                else AudioController.Play("fail");
            });
        }

        public void ShowSettings()
        {
            RectTransform root = NextScreen();
            Ui.Background(root);
            Ui.Label(root, GameState.Txt("الإعدادات", "SETTINGS"), 36, Theme.Mint,
                new Vector2(0, 430), new Vector2(700, 60), TextAnchor.MiddleCenter, FontStyle.Bold);
            Ui.SecondaryButton(root, GameState.Txt("رجوع", "Back"), new Vector2(-840, 470), new Vector2(160, 52), ShowMainMenu, 20);

            Ui.SecondaryButton(root, GameState.Txt("اللغة", "Language") + ": " + (GameState.Arabic ? "العربية" : "English"),
                new Vector2(0, 250), new Vector2(700, 68), delegate
                {
                    GameState.Arabic = !GameState.Arabic;
                    ShowSettings();
                }, 23);
            Ui.SecondaryButton(root, GameState.Txt("الموسيقى", "Music") + ": " + (SaveManager.Data.music ? "ON" : "OFF"),
                new Vector2(0, 150), new Vector2(700, 68), delegate
                {
                    SaveManager.Data.music = !SaveManager.Data.music;
                    SaveManager.Save();
                    AudioController.Apply();
                    ShowSettings();
                }, 23);
            Ui.SecondaryButton(root, GameState.Txt("المؤثرات", "SFX") + ": " + (SaveManager.Data.sfx ? "ON" : "OFF"),
                new Vector2(0, 50), new Vector2(700, 68), delegate
                {
                    SaveManager.Data.sfx = !SaveManager.Data.sfx;
                    SaveManager.Save();
                    ShowSettings();
                }, 23);
            Ui.SecondaryButton(root, GameState.Txt("فتح كل المراحل", "Unlock all levels") + ": " + (SaveManager.Data.unlockAll ? "ON" : "OFF"),
                new Vector2(0, -50), new Vector2(700, 68), delegate
                {
                    SaveManager.Data.unlockAll = !SaveManager.Data.unlockAll;
                    SaveManager.Save();
                    ShowSettings();
                }, 23);
            Ui.Button(root, GameState.Txt("مسح التقدم", "RESET PROGRESS"), new Vector2(0, -170), new Vector2(700, 68),
                delegate
                {
                    SaveManager.Reset();
                    AudioController.Apply();
                    ShowSettings();
                }, Theme.Danger, Theme.Cream, 23);
        }

        public void ShowHow()
        {
            RectTransform root = NextScreen();
            Ui.Background(root);
            Image card = Ui.Panel(root, "Card", Theme.Panel, Vector2.zero, new Vector2(1300, 760));
            Ui.Label(card.transform, GameState.Txt("كيفية اللعب", "HOW TO PLAY"), 38, Theme.Mint,
                new Vector2(0, 310), new Vector2(1100, 60), TextAnchor.MiddleCenter, FontStyle.Bold);
            string text = GameState.Arabic
                ? "١) الأنالوج يسار الأسفل يحرّك الكاميرا داخل الغرفة.\n٢) اضغط على أي شيء لتجميعه، أو اسحبه لشيء آخر لدمجه.\n٣) في الجرد: اضغط عنصراً ثم عنصراً ثانياً لدمجهما.\n٤) اضغط العنصر المصنّع ثم زر استخدام على الباب.\n٥) بعض الغرف فيها أرقام أو رموز أو أضواء؛ اتبع التلميح.\n٦) التلميح يكلف عنصر تلميح أو ٣٠ جوهرة."
                : "1) The bottom-left analog stick pans the room camera.\n2) Tap an object to collect it. Drag it onto another object to combine.\n3) In the inventory: tap one item, then another to combine them.\n4) Select the crafted item and press USE on the door.\n5) Some rooms have digits, runes or lights. Follow the hint.\n6) Hints cost a hint item or 30 gems.";
            Ui.Label(card.transform, text, 24, Theme.Cream, new Vector2(0, 0), new Vector2(1120, 520));
            Ui.SecondaryButton(card.transform, GameState.Txt("رجوع", "Back"), new Vector2(0, -320), new Vector2(240, 58), ShowMainMenu, 21);
        }

        public void ShowCredits()
        {
            RectTransform root = NextScreen();
            Ui.Background(root);
            Image card = Ui.Panel(root, "Card", Theme.Panel, Vector2.zero, new Vector2(1100, 640));
            Ui.Label(card.transform, "DREAM ESCAPE", 50, Theme.Mint, new Vector2(0, 210), new Vector2(1000, 80),
                TextAnchor.MiddleCenter, FontStyle.Bold);
            Ui.Label(card.transform, GameState.Txt("ألغاز لمس • 300 غرفة", "Point-and-click puzzles • 300 rooms"),
                24, Theme.Cream, new Vector2(0, 120), new Vector2(1000, 50));
            Ui.Label(card.transform, "Designed & developed by Nasser", 24, Theme.Cream,
                new Vector2(0, 20), new Vector2(1000, 50), TextAnchor.MiddleCenter, FontStyle.Bold);
            Ui.Label(card.transform, "All rights reserved by Nasser", 24, Theme.Gold,
                new Vector2(0, -50), new Vector2(1000, 50), TextAnchor.MiddleCenter, FontStyle.Bold);
            Ui.Label(card.transform, "Unity • C# • 2D physics • StoreKit", 17, Theme.Cream,
                new Vector2(0, -125), new Vector2(1000, 40));
            Ui.SecondaryButton(card.transform, GameState.Txt("رجوع", "Back"), new Vector2(0, -230), new Vector2(240, 58), ShowMainMenu, 21);
        }

        public void ShowDaily()
        {
            RectTransform root = NextScreen();
            Ui.Background(root);
            DateTime now = DateTime.Now;
            int seed = now.Year * 10000 + now.Month * 100 + now.Day;
            int ch = seed % 6;
            int lv = seed / 6 % 50 + 1;
            Image card = Ui.Panel(root, "Card", Theme.Panel, Vector2.zero, new Vector2(720, 480));
            Ui.Label(card.transform, LevelData.ChapterName(ch) + " • " + lv, 40, Theme.Mint,
                new Vector2(0, 110), new Vector2(640, 70), TextAnchor.MiddleCenter, FontStyle.Bold);
            Ui.Label(card.transform, GameState.Txt("مكافأة مضاعفة ×2", "Double reward ×2"), 24, Theme.Gold,
                new Vector2(0, 30), new Vector2(600, 50));
            Ui.Button(card.transform, GameState.Txt("ابدأ", "START"), new Vector2(0, -70), new Vector2(300, 70),
                delegate { StartLevel(ch, lv, true); }, Theme.Mint, Theme.Deep, 25);
            Ui.SecondaryButton(card.transform, GameState.Txt("رجوع", "Back"), new Vector2(0, -165), new Vector2(200, 50), ShowMainMenu, 20);
        }

        public void StartLevel(int ch, int lv, bool daily = false)
        {
            NextScreen();
            GameState.StartLevel(ch, lv, daily);
            GameObject go = new GameObject("Gameplay");
            gameplay = go.AddComponent<GameplayController>();
            gameplay.Init(screenRoot, LevelData.Plan(ch, lv));
        }

        public void ShowWin()
        {
            RectTransform root = NextScreen();
            Ui.Background(root);
            Image card = Ui.Panel(root, "Card", Theme.Panel, Vector2.zero, new Vector2(680, 520));
            Ui.Label(card.transform, "🎉 " + GameState.Txt("هربت!", "ESCAPED!"), 46, Theme.Mint,
                new Vector2(0, 145), new Vector2(620, 80), TextAnchor.MiddleCenter, FontStyle.Bold);
            Ui.Label(card.transform, new string('★', GameState.LastStars), 38, Theme.Gold,
                new Vector2(0, 55), new Vector2(500, 60));
            Ui.Label(card.transform, GameState.Txt("المكافأة", "Reward") + " +" + GameState.LastReward + " ✦",
                24, Theme.Cream, new Vector2(0, -25), new Vector2(560, 50));
            Ui.Button(card.transform, GameState.Txt("الفصول", "CHAPTERS"), new Vector2(0, -120), new Vector2(320, 66),
                ShowChapters, 23);
            Ui.SecondaryButton(card.transform, GameState.Txt("القائمة", "Menu"), new Vector2(0, -200), new Vector2(240, 54),
                ShowMainMenu, 20);
        }

        public void ShowFail()
        {
            RectTransform root = NextScreen();
            Ui.Background(root);
            Image card = Ui.Panel(root, "Card", Theme.Panel, Vector2.zero, new Vector2(680, 520));
            Ui.Label(card.transform, GameState.Txt("انتهى الوقت!", "TIME UP!"), 44, new Color(1f, 0.45f, 0.45f),
                new Vector2(0, 145), new Vector2(620, 80), TextAnchor.MiddleCenter, FontStyle.Bold);
            Ui.Button(card.transform, GameState.Txt("إعادة المحاولة", "RETRY"), new Vector2(0, 20), new Vector2(320, 70),
                delegate { StartLevel(GameState.Chapter, GameState.Level, GameState.Daily); }, Theme.Mint, Theme.Deep, 23);
            Ui.SecondaryButton(card.transform, GameState.Txt("الفصول", "Chapters"), new Vector2(0, -80), new Vector2(320, 60),
                ShowChapters, 21);
            Ui.SecondaryButton(card.transform, GameState.Txt("القائمة", "Menu"), new Vector2(0, -165), new Vector2(240, 54),
                ShowMainMenu, 20);
        }
    }
}
