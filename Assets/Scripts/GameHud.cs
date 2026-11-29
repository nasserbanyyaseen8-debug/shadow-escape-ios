using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.UI;

namespace DreamEscape
{
    public class GameHud
    {
        public Action<int> OnInventoryClick;
        public Action OnUse;
        public Action OnHint;
        public Action OnTime;
        public Action OnMap;
        public Action OnSkip;
        public Action OnPause;

        private readonly Transform root;
        private Text timeText;
        private Text messageText;
        private Text selectedText;
        private RectTransform inventoryBox;
        private GameObject overlay;
        private List<string> inventory = new List<string>();
        private int selected = -1;

        public Joystick Joystick { get; private set; }
        public bool OverlayOpen { get { return overlay != null; } }

        public GameHud(Transform parent, LevelPlan plan)
        {
            root = parent;
            Build(plan);
        }

        private void Build(LevelPlan plan)
        {
            Image top = Ui.Panel(root, "TopBar", Theme.Panel, new Vector2(0, 472), new Vector2(1840, 66));
            Ui.StretchLabel(top.transform, LevelData.Title(plan.Chapter, plan.Level), 22, Theme.Mint, TextAnchor.MiddleLeft);
            timeText = Ui.Label(top.transform, LevelData.Clue(plan).Length > 0 ? "⏱ " + plan.Time : "⏱", 26, Theme.Gold,
                new Vector2(0, 0), new Vector2(260, 54));
            Ui.Button(top.transform, GameState.Txt("إيقاف", "Pause"), new Vector2(760, 0), new Vector2(130, 44),
                delegate { if (OnPause != null) OnPause(); }, Theme.PanelLight, Theme.Cream, 18);

            Ui.SecondaryButton(root, GameState.Txt("تلميح", "Hint"), new Vector2(-690, 411), new Vector2(150, 48),
                delegate { if (OnHint != null) OnHint(); }, 19);
            Ui.SecondaryButton(root, "+60s", new Vector2(-530, 411), new Vector2(120, 48),
                delegate { if (OnTime != null) OnTime(); }, 19);
            Ui.SecondaryButton(root, GameState.Txt("خريطة", "Map"), new Vector2(-395, 411), new Vector2(140, 48),
                delegate { if (OnMap != null) OnMap(); }, 19);
            Ui.Button(root, GameState.Txt("تخطي", "Skip"), new Vector2(-250, 411), new Vector2(130, 48),
                delegate { if (OnSkip != null) OnSkip(); }, Theme.Danger, Theme.Cream, 19);

            RectTransform joyArea = Ui.Rect("Joystick", root, new Vector2(-860, -390), new Vector2(140, 140));
            Joystick = joyArea.gameObject.AddComponent<Joystick>();
            Joystick.Setup(joyArea);

            Image invPanel = Ui.Panel(root, "Inventory", Theme.Panel, new Vector2(-270, -448), new Vector2(930, 104));
            inventoryBox = Ui.Stretch("Items", invPanel.transform);
            HorizontalLayoutGroup layout = inventoryBox.gameObject.AddComponent<HorizontalLayoutGroup>();
            layout.spacing = 8;
            layout.padding = new RectOffset(12, 12, 10, 10);
            layout.childAlignment = TextAnchor.MiddleLeft;
            layout.childControlWidth = false;
            layout.childControlHeight = true;
            layout.childForceExpandWidth = false;
            layout.childForceExpandHeight = true;
            Mask mask = invPanel.gameObject.AddComponent<Mask>();
            mask.showMaskGraphic = true;

            Ui.Button(root, GameState.Txt("استخدم", "USE"), new Vector2(795, -442), new Vector2(220, 92),
                delegate { if (OnUse != null) OnUse(); }, Theme.Mint, Theme.Deep, 26);

            messageText = Ui.Label(root, "", 20, Theme.Cream, new Vector2(120, -318), new Vector2(1120, 46));
            selectedText = Ui.Label(root, "", 17, Theme.Gold, new Vector2(120, -282), new Vector2(1120, 34));
        }

        public void SetTime(int seconds) { if (timeText != null) timeText.text = "⏱ " + Mathf.Max(0, seconds); }
        public void SetMessage(string text) { if (messageText != null) messageText.text = text; }

        public void SetInventory(List<string> items, int selectedIndex)
        {
            inventory = items;
            selected = selectedIndex;
            RebuildInventory();
        }

        private void RebuildInventory()
        {
            if (inventoryBox == null) return;
            Ui.Clear(inventoryBox);
            if (inventory.Count == 0)
            {
                Ui.StretchLabel(inventoryBox, GameState.Txt("اضغط أو اسحب الأشياء لجمعها", "Tap or drag objects to collect"),
                    18, Theme.Cream);
            }
            else
            {
                for (int i = 0; i < inventory.Count; i++)
                {
                    int index = i;
                    string title = (i == selected ? "✓ " : "") + ItemName(inventory[i]);
                    Button b = Ui.Button(inventoryBox, title, Vector2.zero, new Vector2(112, 78),
                        delegate { if (OnInventoryClick != null) OnInventoryClick(index); },
                        i == selected ? Theme.Mint : Theme.PanelLight,
                        i == selected ? Theme.Deep : Theme.Cream, 16);
                    LayoutElement le = b.gameObject.AddComponent<LayoutElement>();
                    le.preferredWidth = 112;
                    le.minWidth = 112;
                    le.preferredHeight = 78;
                }
            }
            if (selectedText == null) return;
            selectedText.text = selected >= 0 && selected < inventory.Count
                ? GameState.Txt("المحدد", "Selected") + ": " + ItemName(inventory[selected])
                : GameState.Txt("اختر شيئاً من الجرد", "Choose an item from inventory");
        }

        private static string ItemName(string id)
        {
            if (id == "digit") return GameState.Txt("رقم", "Digit");
            return Items.Name(id);
        }

        public void ShowKeypad(int length, Action<string> onKey)
        {
            CloseOverlay();
            overlay = Ui.StretchPanel(root, "KeypadOverlay", new Color(0, 0, 0, 0.82f)).gameObject;
            Image panel = Ui.Panel(overlay.transform, "KeypadPanel", Theme.Panel, Vector2.zero, new Vector2(470, 600));
            Text display = Ui.Label(panel.transform, "", 42, Theme.Mint, new Vector2(0, 210), new Vector2(400, 70));

            string[] keys = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "C", "0", "OK" };
            for (int i = 0; i < keys.Length; i++)
            {
                int col = i % 3;
                int row = i / 3;
                Vector2 pos = new Vector2(-140 + col * 140, 105 - row * 88);
                Color bg = keys[i] == "OK" ? Theme.Mint : Theme.PanelLight;
                Color fg = keys[i] == "OK" ? Theme.Deep : Theme.Cream;
                string key = keys[i];
                Button b = Ui.Button(panel.transform, key, pos, new Vector2(120, 70), null, bg, fg, 26);
                b.onClick.AddListener(delegate
                {
                    AudioController.Play("tap");
                    if (onKey != null) onKey(key);
                    string buffer = display.text;
                    if (key == "C") buffer = "";
                    else if (key != "OK" && buffer.Length < length) buffer += key;
                    else if (key == "OK" && buffer.Length == length) buffer = "";
                    string shown = buffer;
                    while (shown.Length < length) shown += "_";
                    display.text = shown;
                });
            }
            display.text = new string('_', length);
            Ui.SecondaryButton(panel.transform, GameState.Txt("إغلاق", "Close"), new Vector2(0, -248),
                new Vector2(200, 50), CloseOverlay, 19);
        }

        public void ShowPause(Action resume, Action restart, Action chapters)
        {
            CloseOverlay();
            overlay = Ui.StretchPanel(root, "PauseOverlay", new Color(0, 0, 0, 0.82f)).gameObject;
            Image panel = Ui.Panel(overlay.transform, "PausePanel", Theme.Panel, Vector2.zero, new Vector2(500, 430));
            Ui.Label(panel.transform, GameState.Txt("إيقاف مؤقت", "PAUSED"), 42, Theme.Mint, new Vector2(0, 150), new Vector2(420, 70));
            Ui.Button(panel.transform, GameState.Txt("متابعة", "Resume"), new Vector2(0, 60), new Vector2(340, 60), delegate { CloseOverlay(); resume(); }, Theme.Mint, Theme.Deep, 23);
            Ui.SecondaryButton(panel.transform, GameState.Txt("إعادة الغرفة", "Restart"), new Vector2(0, -25), new Vector2(340, 60), restart, 22);
            Ui.SecondaryButton(panel.transform, GameState.Txt("الفصول", "Chapters"), new Vector2(0, -110), new Vector2(340, 60), chapters, 22);
        }

        public void CloseOverlay()
        {
            if (overlay != null) UnityEngine.Object.Destroy(overlay);
            overlay = null;
        }
    }
}
