using System.Collections;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.EventSystems;

namespace DreamEscape
{
    public class ItemObject : MonoBehaviour
    {
        public string Id;
        public int Value;
        public int Index;
        public bool IsDoor;
        public Rigidbody2D Body;
    }

    public class GameplayController : MonoBehaviour
    {
        private LevelPlan plan;
        private Transform uiParent;
        private GameHud hud;
        private Camera cam;
        private Transform worldRoot;
        private ItemObject door;
        private readonly List<ItemObject> items = new List<ItemObject>();

        private ItemObject dragged;
        private Vector2 pressWorld;
        private bool didDrag;

        private readonly List<string> inventory = new List<string>();
        private readonly List<int> digits = new List<int>();
        private int selected = -1;
        private int puzzleStep;
        private bool puzzleBusy;
        private bool solved;
        private float timeLeft;
        private string keypadBuffer = "";

        public void Init(Transform parent, LevelPlan levelPlan)
        {
            uiParent = parent;
            plan = levelPlan;
        }

        private void Start()
        {
            if (plan == null) plan = LevelData.Plan(GameState.Chapter, GameState.Level);
            timeLeft = plan.Time;
            cam = Camera.main;
            if (cam == null)
            {
                GameObject camGo = new GameObject("Main Camera");
                camGo.tag = "MainCamera";
                cam = camGo.AddComponent<Camera>();
            }
            cam.orthographic = true;
            cam.orthographicSize = 500f;
            cam.transform.position = new Vector3(0, 0, -10);
            cam.backgroundColor = Theme.Deep;
            Physics2D.gravity = new Vector2(0, -1.8f);

            BuildWorld();
            hud = new GameHud(uiParent, plan);
            hud.OnInventoryClick = SelectInventory;
            hud.OnUse = UseSelectedOnDoor;
            hud.OnHint = UseHint;
            hud.OnTime = UseTime;
            hud.OnMap = UseMap;
            hud.OnSkip = SkipLevel;
            hud.OnPause = ShowPause;
            hud.SetTime(Mathf.CeilToInt(timeLeft));
            hud.SetMessage(LevelData.Clue(plan));
            if (plan.Kind == PuzzleKind.Memory) StartCoroutine(PlayMemory());
        }

        private void BuildWorld()
        {
            worldRoot = new GameObject("World").transform;

            Sprite room = Resources.Load<Sprite>("Rooms/room" + plan.Chapter);
            GameObject bg = CreateSprite("Room", room, Vector2.zero, new Vector2(2200, 1240), -20, false);
            bg.transform.SetParent(worldRoot, false);

            CreateBounds();

            Sprite doorSprite = Resources.Load<Sprite>("UI/door");
            GameObject doorGo = CreateSprite("Door", doorSprite, new Vector2(820, 0), new Vector2(360, 680), 5, false);
            doorGo.transform.SetParent(worldRoot, false);
            BoxCollider2D doorCol = doorGo.AddComponent<BoxCollider2D>();
            doorCol.size = new Vector2(300, 620);
            door = doorGo.AddComponent<ItemObject>();
            door.Id = "door";
            door.IsDoor = true;

            int count = plan.Collectibles.Count;
            int columns = Mathf.Min(5, Mathf.Max(3, count));
            for (int i = 0; i < count; i++)
            {
                Collectible c = plan.Collectibles[i];
                int col = i % columns;
                int row = i / columns;
                float x = -760 + col * 330 + (i * 37) % 30;
                float y = 300 - row * 245 + (i * 53) % 24;
                Sprite sprite = Resources.Load<Sprite>("Items/" + Items.Icon(c.id, c.value));
                GameObject go = CreateSprite("Item_" + c.id + "_" + i, sprite, new Vector2(x, y),
                    new Vector2(132, 132), 20, true);
                go.transform.SetParent(worldRoot, false);
                Rigidbody2D rb = go.GetComponent<Rigidbody2D>();
                rb.mass = 0.5f;
                rb.gravityScale = 0.18f;
                rb.linearDamping = 0.25f;
                rb.angularDamping = 1f;
                rb.constraints = RigidbodyConstraints2D.FreezeRotation;
                ItemObject obj = go.AddComponent<ItemObject>();
                obj.Id = c.id;
                obj.Value = c.value;
                obj.Index = i;
                obj.Body = rb;
                items.Add(obj);
            }
        }

        private GameObject CreateSprite(string name, Sprite sprite, Vector2 position, Vector2 size, float z, bool physics)
        {
            if (sprite == null)
            {
                Texture2D white = Texture2D.whiteTexture;
                sprite = Sprite.Create(white, new Rect(0, 0, white.width, white.height), new Vector2(0.5f, 0.5f));
            }
            GameObject go = new GameObject(name);
            go.transform.position = new Vector3(position.x, position.y, z);
            SpriteRenderer sr = go.AddComponent<SpriteRenderer>();
            sr.sprite = sprite;
            sr.sortingOrder = Mathf.RoundToInt(z);
            float w = sprite.bounds.size.x > 0.001f ? sprite.bounds.size.x : 1f;
            float h = sprite.bounds.size.y > 0.001f ? sprite.bounds.size.y : 1f;
            go.transform.localScale = new Vector3(size.x / w, size.y / h, 1f);
            if (physics)
            {
                Rigidbody2D rb = go.AddComponent<Rigidbody2D>();
                BoxCollider2D col = go.AddComponent<BoxCollider2D>();
                col.size = new Vector2(w * 0.72f, h * 0.72f);
            }
            return go;
        }

        private void CreateBounds()
        {
            AddWall(new Vector2(0, 620), new Vector2(2200, 20));
            AddWall(new Vector2(0, -620), new Vector2(2200, 20));
            AddWall(new Vector2(-1100, 0), new Vector2(20, 1240));
            AddWall(new Vector2(1100, 0), new Vector2(20, 1240));
        }

        private void AddWall(Vector2 position, Vector2 size)
        {
            GameObject go = new GameObject("Wall");
            go.transform.SetParent(worldRoot, false);
            go.transform.position = new Vector3(position.x, position.y, 0);
            BoxCollider2D col = go.AddComponent<BoxCollider2D>();
            col.size = size;
        }

        private void Update()
        {
            HandleCamera();
            HandlePointer();
            HandleTimer();
        }

        private void HandleCamera()
        {
            if (hud == null || hud.Joystick == null || cam == null) return;
            Vector2 v = hud.Joystick.Value;
            if (v.sqrMagnitude < 0.0001f) return;
            Vector3 p = cam.transform.position;
            p.x += v.x * 620f * Time.deltaTime;
            p.y += v.y * 620f * Time.deltaTime;
            float halfH = cam.orthographicSize;
            float halfW = halfH * cam.aspect;
            float minX = -1100 + halfW;
            float maxX = 1100 - halfW;
            float minY = -620 + halfH;
            float maxY = 620 - halfH;
            p.x = minX > maxX ? 0 : Mathf.Clamp(p.x, minX, maxX);
            p.y = minY > maxY ? 0 : Mathf.Clamp(p.y, minY, maxY);
            p.z = -10;
            cam.transform.position = p;
        }

        private void HandleTimer()
        {
            if (solved || hud == null || hud.OverlayOpen) return;
            timeLeft -= Time.deltaTime;
            hud.SetTime(Mathf.CeilToInt(timeLeft));
            if (timeLeft <= 0)
            {
                timeLeft = 0;
                AudioController.Play("fail");
                GameApp.Instance.ShowFail();
                enabled = false;
            }
        }

        private void HandlePointer()
        {
            if (cam == null || hud == null || hud.OverlayOpen) return;
            Vector2 screen;
            bool down;
            bool held;
            bool up;
            bool overUi;

            if (Input.touchCount > 0)
            {
                Touch touch = Input.GetTouch(0);
                screen = touch.position;
                down = touch.phase == TouchPhase.Began;
                held = touch.phase == TouchPhase.Moved || touch.phase == TouchPhase.Stationary;
                up = touch.phase == TouchPhase.Ended || touch.phase == TouchPhase.Canceled;
                overUi = EventSystem.current != null && EventSystem.current.IsPointerOverGameObject(touch.fingerId);
            }
            else
            {
                screen = Input.mousePosition;
                down = Input.GetMouseButtonDown(0);
                held = Input.GetMouseButton(0);
                up = Input.GetMouseButtonUp(0);
                overUi = EventSystem.current != null && EventSystem.current.IsPointerOverGameObject();
            }

            Vector2 world = cam.ScreenToWorldPoint(new Vector3(screen.x, screen.y, 10f));

            if (down && !overUi)
            {
                Collider2D col = Physics2D.OverlapPoint(world);
                if (col == null) return;
                ItemObject obj = col.GetComponent<ItemObject>();
                if (obj == null) return;
                if (obj.IsDoor)
                {
                    TapDoor();
                    return;
                }
                dragged = obj;
                pressWorld = world;
                didDrag = false;
                obj.Body.bodyType = RigidbodyType2D.Kinematic;
                return;
            }

            if (dragged == null) return;

            if (held && !overUi)
            {
                if ((world - pressWorld).sqrMagnitude > 196f) didDrag = true;
                if (didDrag) dragged.Body.MovePosition(world);
            }

            if (up)
            {
                ItemObject obj = dragged;
                dragged = null;
                obj.Body.bodyType = RigidbodyType2D.Dynamic;
                if (didDrag)
                {
                    didDrag = false;
                    if (Vector2.Distance(obj.transform.position, door.transform.position) < 230f && IsUsable(obj.Id))
                    {
                        string id = obj.Id;
                        Remove(obj);
                        UseItemOnDoor(id);
                        return;
                    }
                    ItemObject target = FindNearest(obj, 130f);
                    if (target != null)
                    {
                        string output = ItemRecipes.Craft(obj.Id, target.Id);
                        if (!string.IsNullOrEmpty(output))
                        {
                            Remove(obj);
                            Remove(target);
                            inventory.Add(output);
                            selected = inventory.Count - 1;
                            AudioController.Play("combine");
                            hud.SetMessage(GameState.Txt("صُنع: ", "Crafted: ") + Items.Name(output));
                            RefreshHud();
                        }
                    }
                }
                else
                {
                    Collect(obj);
                }
            }
        }

        private ItemObject FindNearest(ItemObject from, float range)
        {
            ItemObject best = null;
            float bestDist = range;
            for (int i = 0; i < items.Count; i++)
            {
                ItemObject other = items[i];
                if (other == from) continue;
                float d = Vector2.Distance(other.transform.position, from.transform.position);
                if (d < bestDist)
                {
                    bestDist = d;
                    best = other;
                }
            }
            return best;
        }

        private void Collect(ItemObject obj)
        {
            if ((plan.Kind == PuzzleKind.Sequence && obj.Id == "rune") ||
                (plan.Kind == PuzzleKind.Memory && obj.Id == "orb"))
            {
                PressPuzzle(obj);
                return;
            }
            if (plan.Kind == PuzzleKind.Hidden && obj.Id != "key")
            {
                hud.SetMessage(GameState.Txt("لا يوجد شيء هنا", "Nothing here"));
                AudioController.Play("fail");
                return;
            }
            if (obj.Id == "digit") digits.Add(obj.Value);
            inventory.Add(obj.Id);
            selected = inventory.Count - 1;
            Remove(obj);
            AudioController.Play("pickup");
            hud.SetMessage(GameState.Txt("تم أخذ: ", "Collected: ") +
                (obj.Id == "digit" ? obj.Value.ToString() : Items.Name(obj.Id)));
            if (plan.Kind == PuzzleKind.Keypad && digits.Count == plan.Code.Length)
                hud.SetMessage(GameState.Txt("الأرقام جاهزة • اضغط الباب", "Digits ready • tap the door"));
            RefreshHud();
        }

        private void PressPuzzle(ItemObject obj)
        {
            if (puzzleBusy || solved || puzzleStep >= plan.Sequence.Count) return;
            if (obj.Value == plan.Sequence[puzzleStep])
            {
                SpriteRenderer sr = obj.GetComponent<SpriteRenderer>();
                if (sr != null) sr.color = new Color(0.40f, 0.45f, 0.45f, 1f);
                puzzleStep++;
                AudioController.Play("tap");
                if (puzzleStep >= plan.Sequence.Count) Solve();
            }
            else
            {
                puzzleStep = 0;
                AudioController.Play("fail");
                for (int i = 0; i < items.Count; i++)
                {
                    SpriteRenderer sr = items[i].GetComponent<SpriteRenderer>();
                    if (sr != null) sr.color = Color.white;
                }
                hud.SetMessage(GameState.Txt("خطأ، حاول مرة ثانية", "Wrong, try again"));
                if (plan.Kind == PuzzleKind.Memory) StartCoroutine(PlayMemory());
            }
        }

        private IEnumerator PlayMemory()
        {
            puzzleBusy = true;
            puzzleStep = 0;
            for (int i = 0; i < items.Count; i++)
            {
                SpriteRenderer sr = items[i].GetComponent<SpriteRenderer>();
                if (sr != null) sr.color = Color.white;
            }
            yield return new WaitForSecondsRealtime(0.6f);
            for (int i = 0; i < plan.Sequence.Count; i++)
            {
                int value = plan.Sequence[i];
                ItemObject target = null;
                for (int j = 0; j < items.Count; j++)
                    if (items[j].Id == "orb" && items[j].Value == value) { target = items[j]; break; }
                if (target != null)
                {
                    AudioController.Play("tap");
                    target.transform.localScale *= 1.25f;
                    yield return new WaitForSecondsRealtime(0.24f);
                    target.transform.localScale /= 1.25f;
                }
                yield return new WaitForSecondsRealtime(0.28f);
            }
            puzzleBusy = false;
            hud.SetMessage(GameState.Txt("الآن أعد الترتيب", "Now repeat the order"));
        }

        private void SelectInventory(int index)
        {
            if (index < 0 || index >= inventory.Count) return;
            AudioController.Play("tap");
            if (selected == index)
            {
                selected = -1;
            }
            else if (selected >= 0 && selected < inventory.Count && selected != index)
            {
                string output = ItemRecipes.Craft(inventory[selected], inventory[index]);
                if (!string.IsNullOrEmpty(output))
                {
                    int hi = Mathf.Max(selected, index);
                    int lo = Mathf.Min(selected, index);
                    inventory.RemoveAt(hi);
                    inventory.RemoveAt(lo);
                    inventory.Add(output);
                    selected = inventory.Count - 1;
                    AudioController.Play("combine");
                    hud.SetMessage(GameState.Txt("صُنع: ", "Crafted: ") + Items.Name(output));
                }
                else
                {
                    selected = index;
                    hud.SetMessage(GameState.Txt("لا يمكن دمج هذين", "These do not combine"));
                }
            }
            else
            {
                selected = index;
            }
            RefreshHud();
        }

        private void RefreshHud()
        {
            if (hud != null) hud.SetInventory(inventory, selected);
        }

        private bool IsUsable(string id)
        {
            return id == plan.Output || Items.IsUsable(id);
        }

        private void TapDoor()
        {
            if (solved)
            {
                FinishNow();
                return;
            }
            if (plan.Kind == PuzzleKind.Keypad && digits.Count >= plan.Code.Length)
            {
                ShowKeypad();
                return;
            }
            for (int i = 0; i < inventory.Count; i++)
            {
                if (IsUsable(inventory[i]))
                {
                    selected = i;
                    UseItemOnDoor(inventory[i]);
                    inventory.RemoveAt(i);
                    selected = -1;
                    RefreshHud();
                    return;
                }
            }
            hud.SetMessage(LevelData.Clue(plan));
            AudioController.Play("fail");
        }

        private void UseSelectedOnDoor()
        {
            if (solved) return;
            if (selected < 0 || selected >= inventory.Count)
            {
                hud.SetMessage(GameState.Txt("اختر شيئاً أولاً", "Choose an item first"));
                return;
            }
            string id = inventory[selected];
            if (!IsUsable(id))
            {
                hud.SetMessage(GameState.Txt("هذا الشيء لا يفتح الباب", "This does not open the door"));
                AudioController.Play("fail");
                return;
            }
            inventory.RemoveAt(selected);
            selected = -1;
            RefreshHud();
            UseItemOnDoor(id);
        }

        private void UseItemOnDoor(string id)
        {
            if (solved) return;
            if (!IsUsable(id))
            {
                hud.SetMessage(GameState.Txt("هذا الشيء لا يفتح الباب", "This does not open the door"));
                AudioController.Play("fail");
                return;
            }
            Solve();
        }

        private void Solve()
        {
            if (solved) return;
            solved = true;
            if (door != null)
            {
                SpriteRenderer sr = door.GetComponent<SpriteRenderer>();
                if (sr != null) sr.color = new Color(0.55f, 1f, 0.66f, 1f);
            }
            AudioController.Play("door");
            hud.SetMessage(GameState.Txt("الباب مفتوح!", "Door open!"));
            StartCoroutine(FinishAfterDoor());
        }

        private IEnumerator FinishAfterDoor()
        {
            yield return new WaitForSecondsRealtime(0.45f);
            FinishNow();
        }

        private void FinishNow()
        {
            if (GameState.Finished) return;
            float ratio = timeLeft / Mathf.Max(1f, plan.Time);
            int stars = ratio > 0.6f ? 3 : (ratio > 0.25f ? 2 : 1);
            GameState.FinishLevel(stars, plan.Reward);
            if (GameApp.Instance != null) GameApp.Instance.ShowWin();
            enabled = false;
        }

        private void ShowKeypad()
        {
            keypadBuffer = "";
            hud.ShowKeypad(plan.Code.Length, HandleKeypad);
            hud.SetMessage(GameState.Txt("أدخل الرمز", "Enter the code"));
        }

        private void HandleKeypad(string key)
        {
            if (key == "C")
            {
                keypadBuffer = "";
                return;
            }
            if (key == "OK")
            {
                if (keypadBuffer == plan.Code)
                {
                    hud.CloseOverlay();
                    Solve();
                }
                else
                {
                    keypadBuffer = "";
                    AudioController.Play("fail");
                    hud.SetMessage(GameState.Txt("رمز خاطئ", "Wrong code"));
                }
                return;
            }
            if (keypadBuffer.Length < plan.Code.Length) keypadBuffer += key;
        }

        private void UseHint()
        {
            if (solved) return;
            bool ok = SaveManager.Data.SpendItem("hint") || SaveManager.Data.SpendGems(30);
            if (!ok)
            {
                hud.SetMessage(GameState.Txt("تحتاج تلميحاً أو ٣٠ جوهرة", "Need a hint or 30 gems"));
                return;
            }
            AudioController.Play("hint");
            hud.SetMessage(LevelData.Clue(plan));
        }

        private void UseTime()
        {
            if (solved) return;
            bool ok = SaveManager.Data.SpendItem("time") || SaveManager.Data.SpendGems(45);
            if (!ok)
            {
                hud.SetMessage(GameState.Txt("تحتاج ٤٥ جوهرة", "Need 45 gems"));
                return;
            }
            timeLeft += 60f;
            hud.SetMessage(GameState.Txt("أُضيف ٦٠ ثانية", "+60 seconds"));
        }

        private void UseMap()
        {
            if (solved) return;
            bool ok = SaveManager.Data.Owns("map") || SaveManager.Data.SpendItem("map") || SaveManager.Data.SpendGems(60);
            if (!ok)
            {
                hud.SetMessage(GameState.Txt("تحتاج خريطة أو ٦٠ جوهرة", "Need a map or 60 gems"));
                return;
            }
            AudioController.Play("hint");
            hud.SetMessage(LevelData.Clue(plan));
        }

        private void SkipLevel()
        {
            if (solved) return;
            bool ok = SaveManager.Data.SpendItem("skip") || SaveManager.Data.SpendGems(90);
            if (!ok)
            {
                hud.SetMessage(GameState.Txt("تحتاج ٩٠ جوهرة", "Need 90 gems"));
                return;
            }
            Solve();
        }

        private void ShowPause()
        {
            if (hud.OverlayOpen) return;
            hud.ShowPause(null,
                delegate { GameApp.Instance.StartLevel(plan.Chapter, plan.Level, GameState.Daily); },
                delegate { GameApp.Instance.ShowChapters(); });
        }

        private void Remove(ItemObject obj)
        {
            items.Remove(obj);
            Destroy(obj.gameObject);
        }
    }
}
