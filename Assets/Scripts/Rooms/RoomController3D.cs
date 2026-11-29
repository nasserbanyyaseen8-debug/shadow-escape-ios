using System.Collections.Generic;
using RootedEchoes.Core;
using RootedEchoes.UI;
using UnityEngine;
using UnityEngine.UI;

namespace RootedEchoes.Rooms
{
    /// <summary>
    /// Real 3D room controller: the player stands in a lit room, clicks real
    /// meshes, the camera moves in for inspection, and dials are 3D objects.
    /// </summary>
    public sealed class RoomController3D : MonoBehaviour
    {
        public System.Action OnSolved;
        public System.Action OnMenu;

        private const int SlotCount = 5;
        private const int FlagCount = 7;

        private RectTransform root;
        private RoomWorld3D world;
        private Text titleText;
        private Text statusText;
        private Text hintText;
        private GameObject hintPanel;
        private GameObject actionPanel;
        private Button actionButton;

        private readonly List<string> inventory = new List<string>();
        private readonly bool[] flags = new bool[FlagCount];
        private readonly Button[] slots = new Button[SlotCount];
        private readonly Image[] slotIcons = new Image[SlotCount];
        private readonly Text[] slotLabels = new Text[SlotCount];

        private RoomData room;
        private int chapter;
        private int roomIndex;
        private string selected;
        private bool doorUnlocked;
        private string focusId;
        private System.Action pendingAction;

        private static readonly string[] Glyphs = { "I", "II", "III", "IV" };

        public void Setup(RectTransform screen)
        {
            root = screen;

            Image veil = UiFactory.CreateImage(root, "CinematicVeil",
                new Color(0.01f, 0.02f, 0.025f, 0.16f));
            veil.raycastTarget = false;

            RectTransform header = UiFactory.CreateRect(root, "RoomHeader",
                new Vector2(0f, 0.91f), new Vector2(1f, 1f), Vector2.zero, Vector2.zero);
            titleText = UiFactory.CreateText(header, "Title", string.Empty, 36, GameConstants.Paper,
                TextAnchor.MiddleCenter, FontStyle.Bold);
            titleText.rectTransform.anchorMin = new Vector2(0.18f, 0f);
            titleText.rectTransform.anchorMax = new Vector2(0.82f, 1f);
            titleText.rectTransform.offsetMin = titleText.rectTransform.offsetMax = Vector2.zero;

            UiFactory.CreateButton(header, "Menu", "‹ Menu", () => OnMenu?.Invoke(),
                new Color(0.10f, 0.16f, 0.17f, 0.92f), new Vector2(190f, 66f),
                new Vector2(170f, -40f), new Vector2(0f, 0f), 28);
            UiFactory.CreateButton(header, "Hint", "Hint ?", () => ShowHint(),
                new Color(0.42f, 0.34f, 0.18f, 0.95f), new Vector2(190f, 66f),
                new Vector2(-170f, -40f), new Vector2(1f, 0f), 28);

            RectTransform statusArea = UiFactory.CreateRect(root, "StatusArea",
                new Vector2(0.12f, 0.13f), new Vector2(0.88f, 0.19f), Vector2.zero, Vector2.zero);
            Image statusBg = UiFactory.CreateImage(statusArea, "StatusBg", new Color(0.02f, 0.05f, 0.06f, 0.90f));
            statusBg.raycastTarget = false;
            statusText = UiFactory.CreateText(statusArea, "Status", string.Empty, 26, GameConstants.Paper);
            statusText.rectTransform.anchorMin = new Vector2(0.02f, 0f);
            statusText.rectTransform.anchorMax = new Vector2(0.98f, 1f);
            statusText.rectTransform.offsetMin = statusText.rectTransform.offsetMax = Vector2.zero;

            BuildInventory();
            BuildHintPanel();
            BuildActionPanel();

            GameObject host = new GameObject("RoomWorld3DHost");
            world = host.AddComponent<RoomWorld3D>();
            world.Init(Camera.main);
            world.OnHotspot = OnWorldHotspot;
            world.SetVisible(false);
        }

        public void SetWorldVisible(bool visible)
        {
            if (world != null) world.SetVisible(visible);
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

                Image icon = UiFactory.CreateImage(slot, "Icon", Color.white, null, false);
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
            UiFactory.CreatePanel(panel, "Bg", new Color(0.02f, 0.06f, 0.07f, 0.97f));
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

        private void BuildActionPanel()
        {
            RectTransform panel = UiFactory.Centered(root, "ActionPanel", new Vector2(700f, 210f),
                new Vector2(0f, -215f));
            UiFactory.CreatePanel(panel, "Bg", new Color(0.02f, 0.05f, 0.06f, 0.94f));
            actionPanel = panel.gameObject;

            actionButton = UiFactory.CreateButton(panel, "Action", "Examine",
                () => { System.Action a = pendingAction; if (a != null) a(); },
                new Color(0.70f, 0.58f, 0.32f, 0.97f), new Vector2(560f, 74f),
                new Vector2(0f, 32f), new Vector2(0.5f, 0.5f), 30);

            UiFactory.CreateButton(panel, "Back", "Back to room", () => CloseFocus(),
                new Color(0.16f, 0.26f, 0.25f, 0.97f), new Vector2(320f, 54f),
                new Vector2(0f, -52f), new Vector2(0.5f, 0.5f), 24);
            actionPanel.SetActive(false);
        }

        public void Enter(int newChapter, int newRoom)
        {
            chapter = Mathf.Clamp(newChapter, 0, GameConstants.ChapterCount - 1);
            roomIndex = Mathf.Clamp(newRoom, 0, GameConstants.StagesPerChapter - 1);
            room = RoomGenerator.Get(chapter, roomIndex);

            string state = SaveManager.GetStageState(chapter, roomIndex);
            for (int i = 0; i < FlagCount; i++)
                flags[i] = i < state.Length && state[i] == '1';
            doorUnlocked = flags[5];

            inventory.Clear();
            bool assembled = flags[4];
            if (flags[0] && (!assembled || room.kind == RoomPuzzleKind.Code)) inventory.Add(room.hiddenItem);
            if (flags[1] && !assembled) inventory.Add(room.itemA);
            if (flags[2] && !assembled) inventory.Add(room.itemB);
            if (flags[3]) inventory.Add("note");
            if (assembled) inventory.Add("assembly");

            selected = null;
            focusId = null;
            pendingAction = null;
            if (hintPanel != null) hintPanel.SetActive(false);
            if (actionPanel != null) actionPanel.SetActive(false);

            titleText.text = room.title;
            world.Build(room);
            world.SetDoorOpen(doorUnlocked);
            world.SetObjectDone("hidden", flags[0]);
            world.SetObjectDone("sourceA", flags[1]);
            world.SetObjectDone("sourceB", flags[2]);
            world.SetObjectDone("note", flags[3]);

            int[] targets = room.kind == RoomPuzzleKind.Code
                ? TargetsFromCode(room.code)
                : TargetsFromAssembly(room.combinedName);
            world.SetDialTargets(targets);

            SetStatus(doorUnlocked
                ? "The door stands open. Tap it to step through."
                : "Look closely. Real objects hidden in the room hold the answer.");
            RefreshUI();
        }

        private void OnWorldHotspot(string id)
        {
            if (id == "dial0" || id == "dial1" || id == "dial2")
            {
                if (focusId != "door" || doorUnlocked) return;
                world.RotateDial(id[id.Length - 1] - '0');
                if (world.DialsMatch) UnlockDoor();
                else SetStatus("A ring clicks into place. Two more still wait.");
                return;
            }

            if (doorUnlocked && id == "door")
            {
                OnSolved?.Invoke();
                return;
            }

            switch (id)
            {
                case "hidden":
                    if (flags[0]) SetStatus("The board is already lifted.");
                    else Focus("hidden", "Lift the board", () =>
                    {
                        flags[0] = true;
                        AddItem(room.hiddenItem);
                        world.SetObjectDone("hidden", true);
                        SetStatus("You found " + RoomGenerator.ItemName(room.hiddenItem) + ".");
                        Commit();
                    });
                    break;

                case "sourceA":
                    if (flags[1]) SetStatus("The drawer is already open.");
                    else if (room.kind == RoomPuzzleKind.Assembly && selected != room.hiddenItem)
                        SetStatus("The drawer is jammed. Something small could release it.");
                    else Focus("sourceA", "Open the drawer", () =>
                    {
                        if (room.kind == RoomPuzzleKind.Assembly)
                        {
                            RemoveItem(selected);
                            selected = null;
                        }
                        flags[1] = true;
                        AddItem(room.itemA);
                        world.SetObjectDone("sourceA", true);
                        SetStatus("Inside: " + RoomGenerator.ItemName(room.itemA) + ".");
                        Commit();
                    });
                    break;

                case "sourceB":
                    if (flags[2]) SetStatus("Only dust remains.");
                    else Focus("sourceB", "Search the shelf", () =>
                    {
                        flags[2] = true;
                        AddItem(room.itemB);
                        world.SetObjectDone("sourceB", true);
                        SetStatus("You picked up " + RoomGenerator.ItemName(room.itemB) + ".");
                        Commit();
                    });
                    break;

                case "note":
                    if (flags[3]) SetStatus("The note marks read: " + GlyphLine(room.code) + ".");
                    else Focus("note", "Read the note", () =>
                    {
                        flags[3] = true;
                        AddItem("note");
                        world.SetObjectDone("note", true);
                        SetStatus("A note with three marks: " + GlyphLine(room.code) + ".");
                        Commit();
                    });
                    break;

                case "door":
                    if (room.kind == RoomPuzzleKind.Code && selected == "note")
                    {
                        Focus("door", string.Empty, null);
                        SetStatus("Turn the three real rings to match the note: " + GlyphLine(room.code) + ".");
                    }
                    else if (room.kind == RoomPuzzleKind.Assembly && selected == "assembly")
                    {
                        Focus("door", string.Empty, null);
                        SetStatus("Fit the assembly into the door, then turn the three rings.");
                    }
                    else SetStatus("A three-ring mechanism is set into the door.");
                    break;
            }

            RefreshUI();
        }

        private void Focus(string id, string actionLabel, System.Action solve)
        {
            focusId = id;
            pendingAction = solve;
            world.Focus(id);
            if (string.IsNullOrEmpty(actionLabel))
            {
                actionButton.gameObject.SetActive(false);
            }
            else
            {
                actionButton.gameObject.SetActive(true);
                Text label = actionButton.GetComponentInChildren<Text>();
                if (label != null) label.text = actionLabel;
            }
            actionPanel.SetActive(true);
        }

        private void CloseFocus()
        {
            focusId = null;
            pendingAction = null;
            actionPanel.SetActive(false);
            world.ResetView();
        }

        private void UnlockDoor()
        {
            if (doorUnlocked) return;
            doorUnlocked = true;
            flags[5] = true;
            world.SetDoorOpen(true);
            AudioController.Instance?.Tactile("door");
            SetStatus("The lock gives way. The door is open.");
            Focus("door", "Enter next room", () => OnSolved?.Invoke());
            Commit();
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
                SetStatus("You assembled the " + room.combinedName + ". Use it on the door.");
                Commit();
            }
            else
            {
                SetStatus(RoomGenerator.ItemName(selected) + " and " + RoomGenerator.ItemName(item) +
                          " do not fit together.");
            }
            RefreshUI();
            AudioController.Instance?.Tactile("tap");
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
                "Look at the floor, the drawer and the shelf. In a close-up, objects can be lifted or opened.",
                room.kind == RoomPuzzleKind.Assembly
                    ? "Use the small found object on the drawer, then combine the two pieces in your inventory."
                    : "Read the torn note. Its three marks match the three door rings.",
                room.kind == RoomPuzzleKind.Assembly
                    ? "Use the assembly on the door and turn the rings until all three marks match."
                    : "The ring marks are " + GlyphLine(room.code) + ". Set the door to that order."
            };
            int level = Mathf.Clamp(SaveManager.NextHintLevel(chapter, roomIndex), 0, 2);
            hintText.text = hints[level];
            hintPanel.SetActive(true);
        }

        private void AddItem(string id)
        {
            if (!string.IsNullOrEmpty(id) && !inventory.Contains(id)) inventory.Add(id);
        }

        private void RemoveItem(string id)
        {
            if (!string.IsNullOrEmpty(id)) inventory.Remove(id);
        }

        private void SetStatus(string value)
        {
            if (statusText != null) statusText.text = value;
        }

        private void Commit()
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
                slotIcons[i].sprite = Resources.Load<Sprite>("Art/Items/" + id);
                slotIcons[i].enabled = slotIcons[i].sprite != null;
                slotLabels[i].text = RoomGenerator.ItemName(id);
                Image face = slots[i].targetGraphic as Image;
                if (face != null)
                    face.color = id == selected
                        ? new Color(0.52f, 0.43f, 0.23f, 0.98f)
                        : new Color(0.08f, 0.13f, 0.14f, 0.92f);
            }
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
    }
}
