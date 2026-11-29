using System;
using System.Collections.Generic;
using UnityEngine;

namespace DreamEscape
{
    [Serializable]
    public class CompletionRecord
    {
        public string key;
        public int stars;
        public CompletionRecord() { }
        public CompletionRecord(string k, int s) { key = k; stars = s; }
    }

    [Serializable]
    public class InventoryRecord
    {
        public string id;
        public int count;
        public InventoryRecord() { }
        public InventoryRecord(string i, int c) { id = i; count = c; }
    }

    [Serializable]
    public class SaveData
    {
        public int version = 1;
        public int gems = 180;
        public List<CompletionRecord> completed = new List<CompletionRecord>();
        public List<InventoryRecord> inventory = new List<InventoryRecord>();
        public List<string> features = new List<string>();
        public bool arabic = true;
        public bool music = true;
        public bool sfx = true;
        public bool unlockAll = true;
        public bool demoPayments = true;
        public bool seenIntro = false;

        public static SaveData Fresh()
        {
            SaveData s = new SaveData();
            s.inventory.Add(new InventoryRecord("hint", 5));
            s.inventory.Add(new InventoryRecord("skip", 2));
            s.inventory.Add(new InventoryRecord("time", 3));
            s.inventory.Add(new InventoryRecord("map", 2));
            return s;
        }

        public string Key(int ch, int lv) { return ch + "_" + lv; }

        public bool IsDone(int ch, int lv)
        {
            string k = Key(ch, lv);
            for (int i = 0; i < completed.Count; i++)
                if (completed[i].key == k) return true;
            return false;
        }

        public int Stars(int ch, int lv)
        {
            string k = Key(ch, lv);
            for (int i = 0; i < completed.Count; i++)
                if (completed[i].key == k) return completed[i].stars;
            return 0;
        }

        public void Complete(int ch, int lv, int stars, int reward)
        {
            string k = Key(ch, lv);
            bool found = false;
            for (int i = 0; i < completed.Count; i++)
            {
                if (completed[i].key == k)
                {
                    completed[i].stars = Math.Max(completed[i].stars, stars);
                    found = true;
                    break;
                }
            }
            if (!found) completed.Add(new CompletionRecord(k, stars));
            if (!found) gems += reward;
            SaveManager.Save();
        }

        public int CompletedCount()
        {
            int n = 0;
            for (int ch = 0; ch < 6; ch++)
                for (int lv = 1; lv <= 50; lv++)
                    if (IsDone(ch, lv)) n++;
            return n;
        }

        public int Item(string id)
        {
            for (int i = 0; i < inventory.Count; i++)
                if (inventory[i].id == id) return inventory[i].count;
            return 0;
        }

        public void AddItem(string id, int amount)
        {
            for (int i = 0; i < inventory.Count; i++)
            {
                if (inventory[i].id == id)
                {
                    inventory[i].count += amount;
                    SaveManager.Save();
                    return;
                }
            }
            inventory.Add(new InventoryRecord(id, amount));
            SaveManager.Save();
        }

        public bool SpendItem(string id)
        {
            for (int i = 0; i < inventory.Count; i++)
            {
                if (inventory[i].id == id && inventory[i].count > 0)
                {
                    inventory[i].count--;
                    SaveManager.Save();
                    return true;
                }
            }
            return false;
        }

        public bool BuyItem(string id, int cost)
        {
            if (gems < cost) return false;
            gems -= cost;
            AddItem(id, 1);
            SaveManager.Save();
            return true;
        }

        public void AddGems(int amount)
        {
            gems = Math.Max(0, gems + amount);
            SaveManager.Save();
        }

        public bool SpendGems(int amount)
        {
            if (gems < amount) return false;
            gems -= amount;
            SaveManager.Save();
            return true;
        }

        public bool Owns(string feature) { return features.Contains(feature); }

        public void Grant(string feature)
        {
            if (Owns(feature)) return;
            features.Add(feature);
            AddItem("hint", 10);
            SaveManager.Save();
        }

        public bool ChapterOpen(int ch)
        {
            if (ch <= 0 || unlockAll) return true;
            int done = 0;
            for (int lv = 1; lv <= 50; lv++) if (IsDone(ch - 1, lv)) done++;
            return done >= 3;
        }

        public bool LevelOpen(int ch, int lv)
        {
            if (!ChapterOpen(ch)) return false;
            return unlockAll || lv == 1 || IsDone(ch, lv - 1);
        }
    }

    public static class SaveManager
    {
        private const string Key = "dream_escape_unity_save_v1";
        private static SaveData data;

        public static SaveData Data
        {
            get
            {
                if (data == null) Load();
                return data;
            }
        }

        public static void Load()
        {
            string json = PlayerPrefs.GetString(Key, "");
            if (!string.IsNullOrEmpty(json))
            {
                try
                {
                    SaveData loaded = JsonUtility.FromJson<SaveData>(json);
                    if (loaded != null && loaded.version >= 1)
                    {
                        data = loaded;
                        if (data.completed == null) data.completed = new List<CompletionRecord>();
                        if (data.inventory == null) data.inventory = new List<InventoryRecord>();
                        if (data.features == null) data.features = new List<string>();
                        return;
                    }
                }
                catch (Exception e)
                {
                    Debug.LogWarning("Save load failed: " + e.Message);
                }
            }
            data = SaveData.Fresh();
            Save();
        }

        public static void Save()
        {
            if (data == null) data = SaveData.Fresh();
            PlayerPrefs.SetString(Key, JsonUtility.ToJson(data));
            PlayerPrefs.Save();
        }

        public static void Reset()
        {
            data = SaveData.Fresh();
            Save();
        }
    }

    public static class GameState
    {
        public static int Chapter = 0;
        public static int Level = 1;
        public static bool Daily = false;
        public static bool Finished = false;
        public static int LastStars = 1;
        public static int LastReward = 0;
        public static bool Arabic { get { return SaveManager.Data.arabic; } set { SaveManager.Data.arabic = value; SaveManager.Save(); } }

        public static string Txt(string ar, string en) { return Arabic ? ar : en; }

        public static void StartLevel(int ch, int lv, bool daily = false)
        {
            Chapter = Mathf.Clamp(ch, 0, 5);
            Level = Mathf.Clamp(lv, 1, 50);
            Daily = daily;
            Finished = false;
        }

        public static void FinishLevel(int stars, int reward)
        {
            if (Finished) return;
            Finished = true;
            LastStars = Mathf.Clamp(stars, 1, 3);
            LastReward = reward * (Daily ? 2 : 1);
            SaveManager.Data.Complete(Chapter, Level, LastStars, LastReward);
            AudioController.Play("success");
            AudioController.Play("door");
        }
    }

    public enum PuzzleKind
    {
        Craft, Plant, Clock, Circuit, Mirror, Crystal, Keypad, Hidden, Sequence, Memory
    }

    [Serializable]
    public struct Collectible
    {
        public string id;
        public int value;
        public Collectible(string i, int v) { id = i; value = v; }
    }

    [Serializable]
    public class LevelPlan
    {
        public int Chapter;
        public int Level;
        public PuzzleKind Kind;
        public List<Collectible> Collectibles = new List<Collectible>();
        public string Output = "key";
        public string Code = "";
        public List<int> Sequence = new List<int>();
        public int HiddenIndex;
        public int Time = 240;
        public int Reward = 20;
        public string ClueAr = "";
        public string ClueEn = "";
    }

    public static class LevelData
    {
        private static readonly string[] ChapterNamesAr =
        {
            "حديقة الحلم", "البيت القديم", "برج الساعة", "مختبر الزجاج", "قبو القمر", "الغابة الصامتة"
        };

        private static readonly string[] ChapterNamesEn =
        {
            "Dream Garden", "Old House", "Clock Tower", "Glass Lab", "Moon Vault", "Silent Forest"
        };

        private static readonly string[] ChapterDescAr =
        {
            "أغصان وأحجار ومفاتيح", "أدراج منسية", "تروس وزنبركات", "عدسات وأسلاك", "بلورات ورموز", "أصعب الغرف"
        };

        private static readonly string[] ChapterDescEn =
        {
            "Twigs, stones and keys", "Forgotten drawers", "Gears and springs", "Lenses and wires", "Crystals and runes", "The hardest rooms"
        };

        private static readonly string[] RuneSymbols = { "◆", "●", "▲", "■", "★" };
        private static readonly string[] Decoys =
        {
            "twig", "stone", "leaf", "moss", "crystal", "weight", "gear", "wire"
        };

        public static string ChapterName(int ch)
        {
            ch = Mathf.Clamp(ch, 0, 5);
            return GameState.Arabic ? ChapterNamesAr[ch] : ChapterNamesEn[ch];
        }

        public static string ChapterDesc(int ch)
        {
            ch = Mathf.Clamp(ch, 0, 5);
            return GameState.Arabic ? ChapterDescAr[ch] : ChapterDescEn[ch];
        }

        public static int Reward(int ch, int lv) { return 18 + ch * 5 + lv / 2; }

        private static void Shuffle<T>(IList<T> list, System.Random rng)
        {
            for (int i = list.Count - 1; i > 0; i--)
            {
                int j = rng.Next(i + 1);
                T tmp = list[i];
                list[i] = list[j];
                list[j] = tmp;
            }
        }

        public static LevelPlan Plan(int ch, int lv)
        {
            ch = Mathf.Clamp(ch, 0, 5);
            lv = Mathf.Clamp(lv, 1, 50);
            System.Random rng = new System.Random(ch * 99173 + lv * 7919 + 20261129);
            PuzzleKind kind = (PuzzleKind)((lv - 1) % 10);
            LevelPlan p = new LevelPlan();
            p.Chapter = ch;
            p.Level = lv;
            p.Kind = kind;
            p.Reward = Reward(ch, lv);
            p.Time = Mathf.Max(150, 320 - ch * 12 - lv * 8 / 5);

            List<Collectible> decoyPool = new List<Collectible>();
            for (int i = 0; i < Decoys.Length; i++) decoyPool.Add(new Collectible(Decoys[i], 0));
            Shuffle(decoyPool, rng);

            switch (kind)
            {
                case PuzzleKind.Craft:
                {
                    ItemRecipe recipe = ItemRecipes.All[(lv + ch) % ItemRecipes.All.Count];
                    p.Output = recipe.Output;
                    p.Collectibles.Add(new Collectible(recipe.A, 0));
                    p.Collectibles.Add(new Collectible(recipe.B, 0));
                    int extra = Mathf.Min(2 + ch / 2, decoyPool.Count);
                    for (int i = 0; i < extra; i++) p.Collectibles.Add(decoyPool[i]);
                    Shuffle(p.Collectibles, rng);
                    p.ClueAr = "اجمع " + Items.Name(recipe.A) + " + " + Items.Name(recipe.B) + " وادمجهم، ثم استخدم الناتج على الباب.";
                    p.ClueEn = "Collect " + Items.Name(recipe.A) + " + " + Items.Name(recipe.B) + ", combine them, then use the result on the door.";
                    break;
                }
                case PuzzleKind.Plant:
                    p.Collectibles.Add(new Collectible("water", 0));
                    p.Collectibles.Add(new Collectible("seed", 0));
                    p.Collectibles.Add(new Collectible("leaf", 0));
                    Shuffle(p.Collectibles, rng);
                    p.Output = "sprout";
                    p.ClueAr = "اجمع الماء والبذرة وادمجهم، ثم ضع البرعم على الباب.";
                    p.ClueEn = "Collect water and seed, combine them, then place the sprout on the door.";
                    break;
                case PuzzleKind.Clock:
                    p.Collectibles.Add(new Collectible("gear", 0));
                    p.Collectibles.Add(new Collectible("spring", 0));
                    p.Collectibles.Add(new Collectible("stone", 0));
                    Shuffle(p.Collectibles, rng);
                    p.Output = "clockHand";
                    p.ClueAr = "اجمع الترس والزنبرك وادمجهم، ثم استخدم العقرب على الباب.";
                    p.ClueEn = "Collect the gear and spring, combine them, then use the hand on the door.";
                    break;
                case PuzzleKind.Circuit:
                    p.Collectibles.Add(new Collectible("battery", 0));
                    p.Collectibles.Add(new Collectible("wire", 0));
                    p.Collectibles.Add(new Collectible("crystal", 0));
                    Shuffle(p.Collectibles, rng);
                    p.Output = "fuse";
                    p.ClueAr = "اجمع البطارية والسلك وادمجهم، ثم استخدم الفتيل على الباب.";
                    p.ClueEn = "Collect the battery and wire, combine them, then use the fuse on the door.";
                    break;
                case PuzzleKind.Mirror:
                    p.Collectibles.Add(new Collectible("lens", 0));
                    p.Collectibles.Add(new Collectible("mirror", 0));
                    p.Collectibles.Add(new Collectible("leaf", 0));
                    Shuffle(p.Collectibles, rng);
                    p.Output = "beam";
                    p.ClueAr = "اجمع العدسة والمرآة وادمجهم، ثم وجّه الشعاع إلى الباب.";
                    p.ClueEn = "Collect the lens and mirror, combine them, then aim the beam at the door.";
                    break;
                case PuzzleKind.Crystal:
                    p.Collectibles.Add(new Collectible("moss", 0));
                    p.Collectibles.Add(new Collectible("crystal", 0));
                    p.Collectibles.Add(new Collectible("stone", 0));
                    Shuffle(p.Collectibles, rng);
                    p.Output = "runeKey";
                    p.ClueAr = "اجمع الطحلب والبلورة وادمجهم، ثم استخدم مفتاح الرمز.";
                    p.ClueEn = "Collect moss and crystal, combine them, then use the rune key.";
                    break;
                case PuzzleKind.Keypad:
                {
                    int len = Mathf.Min(5, 3 + ch / 2);
                    string code = "";
                    for (int i = 0; i < len; i++) code += rng.Next(10).ToString();
                    p.Code = code;
                    for (int i = 0; i < code.Length; i++) p.Collectibles.Add(new Collectible("digit", code[i] - '0'));
                    for (int i = 0; i < 2; i++) p.Collectibles.Add(decoyPool[i]);
                    Shuffle(p.Collectibles, rng);
                    p.Output = "key";
                    p.ClueAr = "اجمع الأرقام المبعثرة، ثم افتح لوحة الباب وأدخل: " + code;
                    p.ClueEn = "Collect the scattered digits, then open the door keypad and enter: " + code;
                    break;
                }
                case PuzzleKind.Hidden:
                {
                    for (int i = 0; i < Mathf.Min(7, decoyPool.Count); i++) p.Collectibles.Add(decoyPool[i]);
                    int at = rng.Next(p.Collectibles.Count + 1);
                    p.Collectibles.Insert(at, new Collectible("key", 1));
                    p.HiddenIndex = at;
                    p.Output = "key";
                    p.ClueAr = "المفتاح مخفي بين الأشياء. ابحث عنه واستخدمه على الباب.";
                    p.ClueEn = "The key is hidden among the objects. Find it and use it on the door.";
                    break;
                }
                case PuzzleKind.Sequence:
                {
                    int count = Mathf.Min(4, 3 + ch / 2);
                    for (int i = 0; i < count; i++) p.Collectibles.Add(new Collectible("rune", i));
                    for (int i = 0; i < count; i++) p.Sequence.Add(i);
                    Shuffle(p.Sequence, rng);
                    p.Output = "key";
                    string order = "";
                    for (int i = 0; i < p.Sequence.Count; i++)
                        order += RuneSymbols[p.Sequence[i] % RuneSymbols.Length] + " ";
                    p.ClueAr = "اضغط الرموز بالترتيب: " + order;
                    p.ClueEn = "Press the runes in order: " + order;
                    break;
                }
                case PuzzleKind.Memory:
                    for (int i = 0; i < 3; i++) p.Collectibles.Add(new Collectible("orb", i));
                    p.Sequence.Add(0);
                    p.Sequence.Add(1);
                    p.Sequence.Add(2);
                    Shuffle(p.Sequence, rng);
                    p.Output = "key";
                    p.ClueAr = "تذكّر ترتيب الأضواء ثم أعده.";
                    p.ClueEn = "Watch the lights, then repeat their order.";
                    break;
            }
            return p;
        }

        public static string Clue(LevelPlan plan) { return GameState.Arabic ? plan.ClueAr : plan.ClueEn; }

        public static string KindName(PuzzleKind kind)
        {
            switch (kind)
            {
                case PuzzleKind.Craft: return GameState.Txt("تركيب", "Craft");
                case PuzzleKind.Plant: return GameState.Txt("زراعة", "Grow");
                case PuzzleKind.Clock: return GameState.Txt("ساعة", "Clock");
                case PuzzleKind.Circuit: return GameState.Txt("كهرباء", "Circuit");
                case PuzzleKind.Mirror: return GameState.Txt("مرايا", "Mirror");
                case PuzzleKind.Crystal: return GameState.Txt("بلورات", "Crystal");
                case PuzzleKind.Keypad: return GameState.Txt("رقمي", "Keypad");
                case PuzzleKind.Hidden: return GameState.Txt("مخفي", "Hidden");
                case PuzzleKind.Sequence: return GameState.Txt("تسلسل", "Sequence");
                default: return GameState.Txt("ذاكرة", "Memory");
            }
        }

        public static string Title(int ch, int lv)
        {
            return ChapterName(ch) + "  •  " + lv + "  •  " + KindName(Plan(ch, lv).Kind);
        }
    }

    [Serializable]
    public class ItemRecipe
    {
        public string A;
        public string B;
        public string Output;
        public ItemRecipe(string a, string b, string o) { A = a; B = b; Output = o; }
    }

    public static class ItemRecipes
    {
        public static readonly List<ItemRecipe> All = new List<ItemRecipe>
        {
            new ItemRecipe("twig", "stone", "key"),
            new ItemRecipe("gear", "spring", "clockHand"),
            new ItemRecipe("battery", "wire", "fuse"),
            new ItemRecipe("lens", "mirror", "beam"),
            new ItemRecipe("water", "seed", "sprout"),
            new ItemRecipe("moss", "crystal", "runeKey"),
            new ItemRecipe("handle", "gear", "crank"),
            new ItemRecipe("leaf", "twig", "leafKey"),
            new ItemRecipe("weight", "stone", "heavyKey"),
            new ItemRecipe("fuse", "handle", "powerKey")
        };

        public static string Craft(string a, string b)
        {
            for (int i = 0; i < All.Count; i++)
            {
                ItemRecipe r = All[i];
                if ((r.A == a && r.B == b) || (r.A == b && r.B == a)) return r.Output;
            }
            return null;
        }
    }

    public class ItemDef
    {
        public string Ar;
        public string En;
        public string Icon;
        public ItemDef(string ar, string en, string icon) { Ar = ar; En = en; Icon = icon; }
    }

    public static class Items
    {
        private static readonly Dictionary<string, ItemDef> Defs = new Dictionary<string, ItemDef>
        {
            { "twig", new ItemDef("غصن", "Twig", "twig") },
            { "stone", new ItemDef("حجر", "Stone", "stone") },
            { "leaf", new ItemDef("ورقة", "Leaf", "leaf") },
            { "gear", new ItemDef("ترس", "Gear", "gear") },
            { "spring", new ItemDef("زنبرك", "Spring", "spring") },
            { "battery", new ItemDef("بطارية", "Battery", "battery") },
            { "wire", new ItemDef("سلك", "Wire", "wire") },
            { "lens", new ItemDef("عدسة", "Lens", "lens") },
            { "mirror", new ItemDef("مرآة", "Mirror", "mirror") },
            { "water", new ItemDef("ماء", "Water", "water") },
            { "seed", new ItemDef("بذرة", "Seed", "seed") },
            { "moss", new ItemDef("طحلب", "Moss", "moss") },
            { "crystal", new ItemDef("بلورة", "Crystal", "crystal") },
            { "handle", new ItemDef("مقبض", "Handle", "handle") },
            { "rune", new ItemDef("رمز", "Rune", "rune") },
            { "orb", new ItemDef("ضوء", "Light", "orb") },
            { "weight", new ItemDef("وزن", "Weight", "weight") },
            { "key", new ItemDef("مفتاح", "Key", "key") },
            { "sprout", new ItemDef("برعم", "Sprout", "sprout") },
            { "clockHand", new ItemDef("عقرب ساعة", "Clock hand", "clockHand") },
            { "fuse", new ItemDef("فتيل", "Fuse", "fuse") },
            { "beam", new ItemDef("شعاع", "Beam", "beam") },
            { "runeKey", new ItemDef("مفتاح الرمز", "Rune key", "runeKey") },
            { "crank", new ItemDef("كرانك", "Crank", "crank") },
            { "leafKey", new ItemDef("مفتاح الورقة", "Leaf key", "leafKey") },
            { "heavyKey", new ItemDef("مفتاح ثقيل", "Heavy key", "heavyKey") },
            { "powerKey", new ItemDef("مفتاح الطاقة", "Power key", "powerKey") },
            { "digit", new ItemDef("رقم", "Digit", "digit0") }
        };

        public static string Name(string id)
        {
            ItemDef d;
            if (Defs.TryGetValue(id, out d)) return GameState.Arabic ? d.Ar : d.En;
            return id;
        }

        public static string Icon(string id, int value)
        {
            if (id == "digit") return "digit" + Mathf.Clamp(value, 0, 9);
            if (id == "rune") return "rune";
            if (id == "orb") return "orb";
            ItemDef d;
            if (Defs.TryGetValue(id, out d)) return d.Icon;
            return id;
        }

        public static bool IsUsable(string id)
        {
            return id == "key" || id == "runeKey" || id == "leafKey" || id == "heavyKey" ||
                   id == "powerKey" || id == "sprout" || id == "clockHand" || id == "fuse" ||
                   id == "beam" || id == "crank";
        }
    }

    public class GemProduct
    {
        public string Id;
        public string Ar;
        public string En;
        public int Gems;
        public string Fallback;
        public GemProduct(string id, string ar, string en, int gems, string fallback)
        {
            Id = id; Ar = ar; En = en; Gems = gems; Fallback = fallback;
        }
    }

    public class FeatureProduct
    {
        public string Id;
        public string Ar;
        public string En;
        public string DescAr;
        public string DescEn;
        public string Fallback;
        public FeatureProduct(string id, string ar, string en, string da, string de, string fallback)
        {
            Id = id; Ar = ar; En = en; DescAr = da; DescEn = de; Fallback = fallback;
        }
    }

    public static class Products
    {
        public static readonly List<GemProduct> Gems = new List<GemProduct>
        {
            new GemProduct("com.nasser.shadowescape.gems80", "حزمة البداية", "Starter Pack", 80, "$0.99"),
            new GemProduct("com.nasser.shadowescape.gems260", "حزمة القوة", "Power Pack", 260, "$2.99"),
            new GemProduct("com.nasser.shadowescape.gems700", "حزمة الأسطورة", "Legend Pack", 700, "$6.99"),
            new GemProduct("com.nasser.shadowescape.gems1500", "حزمة الخزانة", "Vault Pack", 1500, "$12.99")
        };

        public static readonly List<FeatureProduct> Features = new List<FeatureProduct>
        {
            new FeatureProduct("com.nasser.shadowescape.premium", "الميزات الكاملة", "Full Premium", "+10 تلميحات وخريطة دائمة", "+10 hints and permanent map", "$4.99"),
            new FeatureProduct("com.nasser.shadowescape.map", "خريطة الغرف", "Room Map", "تلميح تلقائي في كل غرفة", "Auto hint in every room", "$1.99"),
            new FeatureProduct("com.nasser.shadowescape.skins", "ثيمات الأبواب", "Door Themes", "ألوان وأشكال إضافية", "Extra colors and styles", "$2.99")
        };

        public static string Price(string id, string fallback)
        {
            return StoreController.Instance != null ? StoreController.Instance.PriceFor(id, fallback) : fallback;
        }
    }
}
