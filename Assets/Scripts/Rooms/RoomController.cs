using System.Collections.Generic;
using RootedEchoes.Core;
using RootedEchoes.UI;
using UnityEngine;
using UnityEngine.UI;

namespace RootedEchoes.Rooms
{
    /// <summary>
    /// First-person room view: the player looks at a full-bleed room, examines
    /// hotspots, collects objects, combines them in the inventory and opens the
    /// door. Every room is deterministic and always solvable.
    /// </summary>
    public sealed class RoomController : MonoBehaviour
    {
        public System.Action OnSolved;

        private const int SlotCount = 5;
        private const int FlagCount = 7;

        private RectTransform root;
        private RectTransform hotspotLayer;
        private Image background;
        private Text titleText;
        private Text statusText;
        private Text hintText;
        private Text keypadText;
        private GameObject hintPanel;
        private GameObject keypadPanel;

        private GameObject inspectPanel;
        private Image inspectArt;
        private Text inspectTitle;
        private Button inspectAction;
        private System.Action inspectSolve;
        private readonly Button[] dials = new Button[3];
        private readonly Text[] dialLabels = new Text[3];
        private readonly int[] dialValues = new int[3];
        private readonly int[] dialTargets = new int[3];
        private static readonly string[] Glyphs = { "I", "II", "III", "IV" };

        private readonly List<string> inventory = new List<string>();
        private readonly Dictionary<string, Button> hotspots = new Dictionary<string, Button>();
        private readonly bool[] flags = new bool[FlagCount];
        private readonly Button[] slots = new Button[SlotCount];
        private readonly Image[] slotIcons = new Image[SlotCount];
        private readonly Text[] slotLabels = new Text[SlotCount];

        private RoomData room;
        private int chapter;
        private int roomIndex;
        private string selected;
        private bool doorUnlocked;
        private string keypadBuffer = string.Empty;

        public void Setup(RectTransform screen)
        {
            root = screen;

            background = UiFactory.CreateImage(root, "RoomArtwork", Color.white);
            background.raycastTarget = false;

            Image veil = UiFactory.CreateImage(root, "RoomVeil", new Color(0.01f, 0.02f, 0.025f, 0.20f));
            veil.raycastTarget = false;

            hotspotLayer = UiFactory.Stretch(root, "HotspotLayer");

            RectTransform header = UiFactory.CreateRect(root, "RoomHeader",
                new Vector2(0f, 0.91f), new Vector2(1f, 1f), Vector2.zero, Vector2.zero);
            titleText = UiFactory.CreateText(header, "Title", string.Empty, 36, GameConstants.Paper,
                TextAnchor.MiddleCenter, FontStyle.Bold);
            titleText.rectTransform.anchorMin = new Vector2(0.18f, 0f);
            titleText.rectTransform.anchorMax = new Vector2(0.82f, 1f);
            titleText.rectTransform.offsetMin = titleText.rectTransform.offsetMax = Vector2.zero;

            UiFactory.CreateButton(header, "Menu", "‹ Menu", () => OnMenuPressed(),
                new Color(0.10f, 0.16f, 0.17f, 0.92f), new Vector2(190f, 66f),
                new Vector2(170f, -40f), new Vector2(0f, 0f), 28);
            UiFactory.CreateButton(header, "Hint", "Hint ?", () => ShowHint(),
                new Color(0.42f, 0.34f, 0.18f, 0.95f), new Vector2(190f, 66f),
                new Vector2(-170f, -40f), new Vector2(1f, 0f), 28);

            RectTransform statusArea = UiFactory.CreateRect(root, "StatusArea",
                new Vector2(0.12f, 0.13f), new Vector2(0.88f, 0.19f), Vector2.zero, Vector2.zero);
            Image statusBg = UiFactory.CreateImage(statusArea, "StatusBg", new Color(0.02f, 0.05f, 0.06f, 0.88f));
            statusBg.raycastTarget = false;
            statusText = UiFactory.CreateText(statusArea, "Status", string.Empty, 26, GameConstants.Paper);
            statusText.rectTransform.anchorMin = new Vector2(0.02f, 0f);
            statusText.rectTransform.anchorMax = new Vector2(0.98f, 1f);
            statusText.rectTransform.offsetMin = statusText.rectTransform.offsetMax = Vector2.zero;

            BuildInventory();
            BuildHintPanel();
            BuildKeypad();
            BuildInspectPanel();
        }

        public System.Action OnMenu;

        private void OnMenuPressed()
        {
            if (OnMenu != null) OnMenu();
        }

        private void BuildInventory()
        {
            RectTransform panel = UiFactory.Centered(root, "Inventory", new Vector2(1500f, 150f), Vector2.zero);
            panel.anchorMin = panel.anchorMax = new Vector2(0.5f, 0f);
            panel.pivot = new Vector2(0.5f, 0f);
            panel.anchoredPosition = new Vector2(0f, 24f);

            Image panelBg = UiFactory.CreateImage(panel, "InventoryBg", new Color(0.015f, 0.04f, 0.045f, 0.93f));
            panelBg.raycastTarget = false;

            for (int i = 0; i < SlotCount; i++)
            {
                RectTransform slot = UiFactory.Centered(panel, "Slot" + (i + 1),
                    new Vector2(210f, 120f), new Vector2((i - 2) * 250f, 0f));
                Image face = UiFactory.CreateImage(slot, "Face", new Color(0.08f, 0.13f, 0.14f, 0.92f), null, true);
                face.type = Image.Type.Sliced;
                Button button = slot.gameObject.AddComponent<Button>();
                button.targetGraphic = face;
                int index = i;
                button.onClick.AddListener(() => SelectSlot(index));

                Image icon = UiFactory.CreateImage(slot, "Icon", Color.white,
                    Resources.Load<Sprite>("Art/Items/hint"), false);
                icon.rectTransform.anchorMin = new Vector2(0.5f, 0.34f);
                icon.rectTransform.anchorMax = new Vector2(0.5f, 0.34f);
                icon.rectTransform.sizeDelta = new Vector2(62f, 62f);
                icon.rectTransform.anchoredPosition = Vector2.zero;

                Text label = UiFactory.CreateText(slot, "Label", string.Empty, 19, GameConstants.MutedPaper);
                label.rectTransform.anchorMin = new Vector2(0f, 0f);
                label.rectTransform.anchorMax = new Vector2(1f, 0.28f);
                label.rectTransform.offsetMin = label.rectTransform.offsetMax = Vector2.zero;

                slots[i] = button;
                slotIcons[i] = icon;
                slotLabels[i] = label;
            }
        }

        private void BuildHintPanel()
        {
            RectTransform panel = UiFactory.Centered(root, "HintPanel", new Vector2(1020f, 380f), Vector2.zero);
            Image bg = UiFactory.CreateImage(panel, "Bg", new Color(0.02f, 0.06f, 0.07f, 0.97f));
            bg.type = Image.Type.Sliced;
            hintPanel = panel.gameObject;

            Text heading = UiFactory.CreateText(panel, "Heading", "GENTLE HINT", 38, GameConstants.Gold,
                TextAnchor.MiddleCenter, FontStyle.Bold);
            heading.rectTransform.anchorMin = new Vector2(0f, 0.72f);
            heading.rectTransform.anchorMax = new Vector2(1f, 0.96f);
            heading.rectTransform.offsetMin = heading.rectTransform.offsetMax = Vector2.zero;

            hintText = UiFactory.CreateText(panel, "Body", string.Empty, 30, GameConstants.Paper);
            hintText.rectTransform.anchorMin = new Vector2(0.08f, 0.20f);
            hintText.rectTransform.anchorMax = new Vector2(0.92f, 0.72f);
            hintText.rectTransform.offsetMin = hintText.rectTransform.offsetMax = Vector2.zero;

            UiFactory.CreateButton(panel, "Close", "Understood", () => hintPanel.SetActive(false),
                new Color(0.26f, 0.36f, 0.32f, 0.96f), new Vector2(320f, 70f),
                new Vector2(0f, 0.10f), new Vector2(0.5f, 0.10f), 26);
            hintPanel.SetActive(false);
        }

        private void BuildKeypad()
        {
            RectTransform panel = UiFactory.Centered(root, "Keypad", new Vector2(520f, 640f), Vector2.zero);
            Image bg = UiFactory.CreateImage(panel, "Bg", new Color(0.015f, 0.04f, 0.05f, 0.98f));
            bg.type = Image.Type.Sliced;
            keypadPanel = panel.gameObject;

            Text heading = UiFactory.CreateText(panel, "Heading", "ENTER THE CODE", 34, GameConstants.Gold,
                TextAnchor.MiddleCenter, FontStyle.Bold);
            heading.rectTransform.anchorMin = new Vector2(0f, 0.84f);
            heading.rectTransform.anchorMax = new Vector2(1f, 0.98f);
            heading.rectTransform.offsetMin = heading.rectTransform.offsetMax = Vector2.zero;

            keypadText = UiFactory.CreateText(panel, "Digits", "_ _ _", 52, GameConstants.Paper);
            keypadText.rectTransform.anchorMin = new Vector2(0f, 0.68f);
            keypadText.rectTransform.anchorMax = new Vector2(1f, 0.84f);
            keypadText.rectTransform.offsetMin = keypadText.rectTransform.offsetMax = Vector2.zero;

            string[] keys = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "C", "0", "OK" };
            for (int i = 0; i < keys.Length; i++)
            {
                int col = i % 3;
                int row = i / 3;
                Vector2 pos = new Vector2((col - 1) * 140f, (1 - row) * 100f - 90f);
                string key = keys[i];
                UiFactory.CreateButton(panel, "Key" + key, key, () => KeypadPress(key),
                    new Color(0.12f, 0.20f, 0.21f, 0.96f), new Vector2(118f, 96f),
                    pos, new Vector2(0.5f, 0.5f), 34);
            }
            keypadPanel.SetActive(false);
        }

        /// <summary>
        /// Cinematic close-up layer. Clicking a room hotspot zooms into an
        /// original object image; mechanical doors expose three rotating dials.
        /// </summary>
        private void BuildInspectPanel()
        {
            RectTransform panel = UiFactory.Centered(root, "InspectPanel", new Vector2(1500f, 940f), Vector2.zero);
            Image bg = UiFactory.CreateImage(panel, "Backdrop", new Color(0.01f, 0.02f, 0.025f, 0.985f));
            bg.type = Image.Type.Sliced;
            bg.raycastTarget = true;
            inspectPanel = panel.gameObject;

            inspectArt = UiFactory.CreateImage(panel, "CloseUp", Color.white);
            inspectArt.raycastTarget = false;
            inspectArt.rectTransform.anchorMin = new Vector2(0.04f, 0.14f);
            inspectArt.rectTransform.anchorMax = new Vector2(0.96f, 0.88f);
            inspectArt.rectTransform.offsetMin = inspectArt.rectTransform.offsetMax = Vector2.zero;

            inspectTitle = UiFactory.CreateText(panel, "InspectTitle", string.Empty, 38, GameConstants.Gold,
                TextAnchor.MiddleCenter, FontStyle.Bold);
            inspectTitle.rectTransform.anchorMin = new Vector2(0f, 0.88f);
            inspectTitle.rectTransform.anchorMax = new Vector2(1f, 0.98f);
            inspectTitle.rectTransform.offsetMin = inspectTitle.rectTransform.offsetMax = Vector2.zero;

            for (int i = 0; i < 3; i++)
            {
                RectTransform dial = UiFactory.Centered(panel, "Dial" + (i + 1),
                    new Vector2(150f, 150f), new Vector2((i - 1) * 250f, 40f));
                Image face = UiFactory.CreateImage(dial, "Face", new Color(0.06f, 0.12f, 0.12f, 0.97f), null, true);
                Image ring = UiFactory.CreateImage(dial, "Ring", Color.white,
                    Resources.Load<Sprite>("Art/Items/gear"), false);
                ring.raycastTarget = false;
                Text glyph = UiFactory.CreateText(dial, "Glyph", Glyphs[0], 40, GameConstants.Paper,
                    TextAnchor.MiddleCenter, FontStyle.Bold);
                glyph.rectTransform.anchorMin = new Vector2(0f, 0f);
                glyph.rectTransform.anchorMax = new Vector2(1f, 1f);
                glyph.rectTransform.offsetMin = glyph.rectTransform.offsetMax = Vector2.zero;
                Button button = dial.gameObject.AddComponent<Button>();
                button.targetGraphic = face;
                int index = i;
                button.onClick.AddListener(() => RotateDial(index));
                dials[i] = button;
                dialLabels[i] = glyph;
            }

            inspectAction = UiFactory.CreateButton(panel, "Interact", "Take", () => InspectInteract(),
                new Color(0.70f, 0.58f, 0.32f, 0.97f), new Vector2(360f, 82f),
                new Vector2(0f, -250f), new Vector2(0.5f, 0.5f), 32);

            UiFactory.CreateButton(panel, "CloseInspect", "Back to room", () => inspectPanel.SetActive(false),
                new Color(0.16f, 0.26f, 0.25f, 0.97f), new Vector2(320f, 68f),
                new Vector2(0f, 26f), new Vector2(0.5f, 0f), 26);

            inspectPanel.SetActive(false);
        }

        private void OpenInspect(string heading, string artName, int[] targets, System.Action solve)
        {
            inspectTitle.text = heading;
            Sprite art = Resources.Load<Sprite>("Art/Inspect/" + artName);
            inspectArt.sprite = art;
            inspectArt.enabled = art != null;
            inspectSolve = solve;

            bool hasDials = targets != null;
            for (int i = 0; i < 3; i++)
            {
                dialValues[i] = 0;
                dialLabels[i].text = Glyphs[0];
                dials[i].gameObject.SetActive(hasDials);
                if (hasDials) dialTargets[i] = Mathf.Clamp(targets[i], 0, Glyphs.Length - 1);
            }
            inspectAction.gameObject.SetActive(!hasDials);
            inspectPanel.SetActive(true);
        }

        private void RotateDial(int index)
        {
            dialValues[index] = (dialValues[index] + 1) % Glyphs.Length;
            dialLabels[index].text = Glyphs[dialValues[index]];
            AudioController.Instance?.Tactile("tap");
            for (int i = 0; i < 3; i++)
                if (dialValues[i] != dialTargets[i]) return;

            System.Action solved = inspectSolve;
            inspectSolve = null;
            inspectPanel.SetActive(false);
            AudioController.Instance?.Tactile("door");
            if (solved != null) solved();
        }

        private void InspectInteract()
        {
            System.Action solved = inspectSolve;
            inspectSolve = null;
            inspectPanel.SetActive(false);
            AudioController.Instance?.Tactile("pickup");
            if (solved != null) solved();
        }

        private static int[] TargetsFromCode(string code)
        {
            int[] result = new int[3];
            for (int i = 0; i < 3; i++)
            {
                int digit = i < code.Length ? (code[i] - '0') : 0;
                result[i] = Mathf.Abs(digit) % Glyphs.Length;
            }
            return result;
        }

        private static int[] TargetsFromAssembly(string name)
        {
            int[] result = new int[3];
            string value = string.IsNullOrEmpty(name) ? "Root" : name;
            for (int i = 0; i < 3; i++)
            {
                char c = value[Mathf.Min(i * 2 + 1, value.Length - 1)];
                result[i] = Mathf.Abs((int)c) % Glyphs.Length;
            }
            return result;
        }

        private static string GlyphLine(string code)
        {
            int[] targets = TargetsFromCode(code);
            return Glyphs[targets[0]] + " · " + Glyphs[targets[1]] + " · " + Glyphs[targets[2]];
        }

        private void KeypadPress(string key)
        {
            if (key == "C")
            {
                keypadBuffer = string.Empty;
                SetStatus("Code cleared.");
            }
            else if (key == "OK")
            {
                if (keypadBuffer == room.code)
                {
                    UnlockDoor();
                    keypadPanel.SetActive(false);
                }
                else
                {
                    SetStatus("Those digits do not move the lock.");
                    keypadBuffer = string.Empty;
                }
            }
            else if (keypadBuffer.Length < 3)
            {
                keypadBuffer += key;
            }
            keypadText.text = keypadBuffer.PadRight(3, '_').Insert(1, " ").Insert(3, " ");
            AudioController.Instance?.Tactile("tap");
        }

        public void Enter(int newChapter, int newRoom)
        {
            chapter = Mathf.Clamp(newChapter, 0, GameConstants.ChapterCount - 1);
            roomIndex = Mathf.Clamp(newRoom, 0, GameConstants.StagesPerChapter - 1);
            room = RoomGenerator.Get(chapter, roomIndex);

            Sprite art = Resources.Load<Sprite>(room.artPath);
            if (art != null)
            {
                background.sprite = art;
                background.color = Color.white;
            }
            else
            {
                background.sprite = null;
                background.color = GameConstants.DeepInk;
            }

            titleText.text = room.title;
            selected = null;
            keypadBuffer = string.Empty;
            if (hintPanel != null) hintPanel.SetActive(false);
            if (keypadPanel != null) keypadPanel.SetActive(false);
            if (inspectPanel != null) inspectPanel.SetActive(false);
            inspectSolve = null;

            string state = SaveManager.GetStageState(chapter, roomIndex);
            for (int i = 0; i < FlagCount; i++)
                flags[i] = i < state.Length && state[i] == '1';
            doorUnlocked = flags[5];

            inventory.Clear();
            bool assembled = flags[4];
            // Consumed pieces must not reappear beside the finished assembly.
            if (flags[0] && (!assembled || room.kind == RoomPuzzleKind.Code)) inventory.Add(room.hiddenItem);
            if (flags[1] && !assembled) inventory.Add(room.itemA);
            if (flags[2] && !assembled) inventory.Add(room.itemB);
            if (flags[3]) inventory.Add("note");
            if (assembled) inventory.Add("assembly");

            for (int i = hotspotLayer.childCount - 1; i >= 0; i--)
                Destroy(hotspotLayer.GetChild(i).gameObject);
            hotspots.Clear();
            for (int i = 0; i < room.hotspots.Count; i++)
                CreateHotspot(room.hotspots[i]);

            SetStatus(doorUnlocked
                ? "The door is open. Step through when you are ready."
                : "Look around. Examine anything that seems out of place.");
            RefreshUI();
        }

        private void CreateHotspot(RoomHotspot spot)
        {
            RectTransform area = UiFactory.Centered(hotspotLayer, "Hotspot_" + spot.id, spot.size, spot.position);
            Image icon = UiFactory.CreateImage(area, "Icon", new Color(1f, 1f, 1f, 0.92f),
                Resources.Load<Sprite>("Art/Items/" + spot.icon), true);
            icon.rectTransform.anchorMin = new Vector2(0.12f, 0.20f);
            icon.rectTransform.anchorMax = new Vector2(0.88f, 0.94f);
            icon.rectTransform.offsetMin = icon.rectTransform.offsetMax = Vector2.zero;

            Text label = UiFactory.CreateText(area, "Label", spot.label, 20, GameConstants.Paper);
            label.rectTransform.anchorMin = new Vector2(0f, 0f);
            label.rectTransform.anchorMax = new Vector2(1f, 0.22f);
            label.rectTransform.offsetMin = label.rectTransform.offsetMax = Vector2.zero;

            Button button = area.gameObject.AddComponent<Button>();
            button.targetGraphic = icon;
            string id = spot.id;
            button.onClick.AddListener(() => OnHotspot(id));
            hotspots[id] = button;
        }

        private void OnHotspot(string id)
        {
            if (doorUnlocked && id == "door")
            {
                if (OnSolved != null) OnSolved();
                return;
            }

            switch (id)
            {
                case "hidden":
                    if (!flags[0])
                    {
                        OpenInspect("Loose floorboard", "floorboard", null, () =>
                        {
                            flags[0] = true;
                            AddItem(room.hiddenItem);
                            SetStatus("You found " + RoomGenerator.ItemName(room.hiddenItem) + ".");
                            SaveState();
                            RefreshUI();
                        });
                    }
                    else SetStatus("Nothing else hides there.");
                    break;

                case "sourceA":
                    if (flags[1]) SetStatus("The container is already open.");
                    else if (room.kind == RoomPuzzleKind.Assembly && selected != room.hiddenItem)
                    {
                        SetStatus("It is stuck. A smaller object might release it.");
                    }
                    else
                    {
                        OpenInspect("Carved drawer", "drawer", null, () =>
                        {
                            if (room.kind == RoomPuzzleKind.Assembly)
                            {
                                RemoveItem(selected);
                                selected = null;
                            }
                            flags[1] = true;
                            AddItem(room.itemA);
                            SetStatus("Inside: " + RoomGenerator.ItemName(room.itemA) + ".");
                            SaveState();
                            RefreshUI();
                        });
                    }
                    break;

                case "sourceB":
                    if (flags[2]) SetStatus("Only dust remains.");
                    else
                    {
                        OpenInspect("Dusty shelf", "shelf", null, () =>
                        {
                            flags[2] = true;
                            AddItem(room.itemB);
                            SetStatus("You picked up " + RoomGenerator.ItemName(room.itemB) + ".");
                            SaveState();
                            RefreshUI();
                        });
                    }
                    break;

                case "note":
                    if (flags[3]) SetStatus("The note reads: " + GlyphLine(room.code) + ".");
                    else
                    {
                        OpenInspect("Torn note", "note", null, () =>
                        {
                            flags[3] = true;
                            AddItem("note");
                            SetStatus("A note with three marks. Select it to read them.");
                            SaveState();
                            RefreshUI();
                        });
                    }
                    break;

                case "door":
                    if (room.kind == RoomPuzzleKind.Code)
                    {
                        if (selected == "note")
                            OpenInspect("Door mechanism", "door_mechanism",
                                TargetsFromCode(room.code), UnlockDoor);
                        else SetStatus("Three marked dials sit beside the handle. The note shows their order.");
                    }
                    else if (selected == "assembly")
                        OpenInspect("Door mechanism", "door_mechanism",
                            TargetsFromAssembly(room.combinedName), UnlockDoor);
                    else SetStatus("The door has a socket shaped like two joined pieces.");
                    break;
            }

            RefreshUI();
        }

        private void SelectSlot(int index)
        {
            if (index >= inventory.Count) return;
            string item = inventory[index];

            if (string.IsNullOrEmpty(selected))
            {
                selected = item;
                SetStatus(RoomGenerator.ItemName(item) + " — " + RoomGenerator.ItemDescription(item));
            }
            else if (selected == item)
            {
                selected = null;
                SetStatus("Nothing selected.");
            }
            else if (room.kind == RoomPuzzleKind.Assembly && !flags[4] &&
                     ((selected == room.itemA && item == room.itemB) ||
                      (selected == room.itemB && item == room.itemA)))
            {
                RemoveItem(selected);
                RemoveItem(item);
                selected = null;
                flags[4] = true;
                AddItem("assembly");
                SetStatus("You assembled the " + room.combinedName + ". It fits the door.");
                SaveState();
            }
            else
            {
                SetStatus(RoomGenerator.ItemName(selected) + " and " + RoomGenerator.ItemName(item) +
                          " do not fit together.");
            }
            RefreshUI();
            AudioController.Instance?.Tactile("tap");
        }

        private void UnlockDoor()
        {
            if (doorUnlocked) return;
            doorUnlocked = true;
            flags[5] = true;
            SetStatus("The lock gives way. The door is open.");
            AudioController.Instance?.Tactile("door");
            SaveState();
            RefreshUI();
        }

        private void AddItem(string id)
        {
            if (!string.IsNullOrEmpty(id) && !inventory.Contains(id)) inventory.Add(id);
        }

        private void RemoveItem(string id)
        {
            if (!string.IsNullOrEmpty(id)) inventory.Remove(id);
        }

        private void ShowHint()
        {
            if (SaveManager.Profile != null && !SaveManager.Profile.settings.hintMode)
            {
                SetStatus("Hint Mode is turned off in Settings.");
                return;
            }

            string[] hints =
            {
                "Examine the floor and the two containers. Objects open when you look closely at them.",
                room.kind == RoomPuzzleKind.Assembly
                    ? "Use the found object on the left drawer, then combine both pieces in your inventory."
                    : "The torn note carries three marks. Select it, then turn the three door dials.",
                room.kind == RoomPuzzleKind.Assembly
                    ? "Use the assembly on the door and turn the rings until all three marks match."
                    : "The dial marks are " + GlyphLine(room.code) + ". Set the door to that order."
            };
            int level = Mathf.Clamp(SaveManager.NextHintLevel(chapter, roomIndex), 0, 2);
            hintText.text = hints[level];
            hintPanel.SetActive(true);
        }

        private void SetStatus(string value)
        {
            if (statusText != null) statusText.text = value;
        }

        private void SaveState()
        {
            char[] chars = new char[FlagCount];
            for (int i = 0; i < FlagCount; i++) chars[i] = flags[i] ? '1' : '0';
            SaveManager.SetStageState(chapter, roomIndex, new string(chars));
        }

        private void RefreshUI()
        {
            for (int i = 0; i < SlotCount; i++)
            {
                bool has = i < inventory.Count;
                slots[i].gameObject.SetActive(has);
                if (!has) continue;
                string id = inventory[i];
                Sprite sprite = Resources.Load<Sprite>("Art/Items/" + (id == "assembly" ? "assembly" : id));
                slotIcons[i].sprite = sprite;
                slotIcons[i].enabled = sprite != null;
                slotLabels[i].text = RoomGenerator.ItemName(id);
                Image face = slots[i].targetGraphic as Image;
                if (face != null)
                    face.color = id == selected
                        ? new Color(0.52f, 0.43f, 0.23f, 0.98f)
                        : new Color(0.08f, 0.13f, 0.14f, 0.92f);
            }

            foreach (var pair in hotspots)
            {
                Text label = pair.Value.GetComponentInChildren<Text>();
                Image icon = pair.Value.targetGraphic as Image;
                bool done = false;
                switch (pair.Key)
                {
                    case "hidden": done = flags[0]; break;
                    case "sourceA": done = flags[1]; break;
                    case "sourceB": done = flags[2]; break;
                    case "note": done = flags[3]; break;
                }
                if (icon != null)
                    icon.color = done ? new Color(0.55f, 0.62f, 0.58f, 0.42f)
                                      : new Color(1f, 1f, 1f, 0.92f);
                if (label != null)
                {
                    string baseLabel = label.text.Replace(" ✓", string.Empty);
                    label.text = done ? baseLabel + " ✓" : baseLabel;
                }
            }

            Button doorButton;
            if (hotspots.TryGetValue("door", out doorButton))
            {
                Text label = doorButton.GetComponentInChildren<Text>();
                if (label != null) label.text = doorUnlocked ? "Enter next room →" : "Carved door";
            }
        }
    }
}
