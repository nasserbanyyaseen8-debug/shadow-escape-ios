using RootedEchoes.Rooms;

namespace RootedEchoes.Core
{
    /// <summary>
    /// Lightweight bilingual text layer. Arabic is the default; English can be
    /// selected in Settings and is persisted with the rest of the profile.
    /// </summary>
    public static class Localization
    {
        public static bool IsArabic
        {
            get
            {
                return SaveManager.Profile == null || SaveManager.Profile.settings == null ||
                       SaveManager.Profile.settings.language == 0;
            }
        }

        public static void SetLanguage(int value)
        {
            if (SaveManager.Profile == null) SaveManager.Load();
            SaveManager.Profile.settings.language = value == 1 ? 1 : 0;
            SaveManager.Save();
            ApplyToActiveTexts();
        }

        private static void ApplyToActiveTexts()
        {
            var texts = UnityEngine.Object.FindObjectsByType<UnityEngine.UI.Text>(
                UnityEngine.FindObjectsSortMode.None);
            for (int i = 0; i < texts.Length; i++)
                if (texts[i] != null) texts[i].SetAllDirty();
        }

        public static string T(string key)
        {
            if (IsArabic)
            {
                switch (key)
                {
                    case "loading_heading": return "جارٍ تجهيز الغرف...";
                    case "loading": return "جارٍ التحميل...";
                    case "skip": return "اضغط للتخطي";
                    case "game_title": return "الغرف المخفية";
                    case "game_subtitle": return "مغامرة ألغاز من منظور الشخص الأول";
                    case "chapters_title": return "الفصول";
                    case "originality_notice": return "كل الألغاز والتخطيطات والأشكال والرموز والأسماء والواجهة أعمال أصلية من ناصر. لم يُنسخ أي أصل أو تصميم من ألعاب أخرى.";
                    case "resume": return "متابعة";
                    case "menu": return "‹ القائمة";
                    case "hint": return "تلميح ؟";
                    case "back": return "رجوع";
                    case "understood": return "فهمت";
                    case "settings": return "الإعدادات";
                    case "credits": return "الاعتمادات";
                    case "chapters": return "الفصول ١ - ٥";
                    case "continue": return "متابعة الرحلة";
                    case "begin": return "ابدأ الرحلة";
                    case "new_journey": return "رحلة جديدة";
                    case "saved": return "الرحلة المحفوظة: ";
                    case "locked": return "مقفل";
                    case "complete": return "مكتمل";
                    case "language": return "اللغة";
                    case "language_ar": return "العربية";
                    case "language_en": return "English";
                    case "music": return "الموسيقى";
                    case "sfx": return "المؤثرات";
                    case "ambience": return "الأجواء";
                    case "hint_mode": return "وضع التلميحات";
                    case "gentle_hint": return "تلميح لطيف";
                    case "hint_off": return "وضع التلميحات مغلق في الإعدادات.";
                    case "examine": return "افحص";
                    case "lift_board": return "ارفع اللوح";
                    case "open_drawer": return "افتح الدرج";
                    case "search_shelf": return "ابحث في الرف";
                    case "read_note": return "اقرأ الورقة";
                    case "enter_next": return "ادخل الغرفة التالية";
                    case "back_room": return "العودة للغرفة";
                    case "room_look": return "انظر جيداً. الأشياء المخفية في الغرفة تحمل الحل.";
                    case "room_open": return "الباب مفتوح. اضغط عليه للمتابعة.";
                    case "board_lifted": return "اللوح مرفوع بالفعل.";
                    case "drawer_open": return "الدرج مفتوح بالفعل.";
                    case "dust": return "لم يبقَ إلا الغبار.";
                    case "jammed": return "الدرج عالق. شيء صغير قد يحرّره.";
                    case "found": return "وجدت {0}.";
                    case "inside": return "بالداخل: {0}.";
                    case "picked": return "أخذت {0}.";
                    case "note_marks": return "علامات الورقة: {0}.";
                    case "door_socket": return "في الباب آلية بثلاث حلقات منقوشة.";
                    case "door_dials": return "دوّر الحلقات الثلاث لتطابق العلامات: {0}.";
                    case "door_fit": return "ركّب المكوّن في الباب، ثم دوّر الحلقات الثلاث.";
                    case "unlocked": return "انفتح القفل. الباب مفتوح الآن.";
                    case "ring_click": return "استقرّت حلقة. بقيت حلقات أخرى.";
                    case "nothing_selected": return "لا شيء محدد.";
                    case "no_fit": return "{0} و{1} لا يتناسبان معاً.";
                    case "assembled": return "ركّبت {0}. استخدمه على الباب.";
                    case "hint_general": return "افحص الأرضية والدرج والرف. في اللقطة القريبة يمكن رفع الأشياء أو فتحها.";
                    case "hint_assembly": return "استخدم الشيء الصغير على الدرج، ثم اركّب القطعتين في المخزون.";
                    case "hint_code": return "اقرأ الورقة الممزقة. علاماتها الثلاث تطابق حلقات الباب.";
                    case "hint_assembly_final": return "استخدم المكوّن على الباب ودوّر الحلقات حتى تتطابق العلامات الثلاث.";
                    case "hint_code_final": return "علامات الحلقات هي {0}. اضبط الباب على هذا الترتيب.";
                    case "room": return "الغرفة {0:00}";
                    case "rooms": return " / {0} غرفة";
                    case "chapter_complete": return "اكتمل الفصل {0}";
                    case "stage_complete": return "انتهيت من الغرفة {0}. الطريق التالي مفتوح.";
                    case "finale": return "اكتملت الرحلة";
                    case "paused": return "توقّف مؤقت";
                    case "saved_progress": return "تُحفظ رحلتك تلقائياً.";
                    case "next_room": return "الغرفة التالية";
                    case "next_chapter": return "ادخل الفصل التالي";
                    case "return_menu": return "العودة للقائمة";
                    case "developer": return "المطوّر: ناصر";
                    case "creator": return "المصمّم والمبتكر: ناصر";
                    default: return key;
                }
            }

            switch (key)
            {
                case "loading_heading": return "Preparing the rooms...";
                case "loading": return "Loading...";
                case "skip": return "Tap to skip";
                case "game_title": return "HIDDEN ROOMS";
                case "game_subtitle": return "a first-person puzzle journey";
                case "chapters_title": return "CHAPTERS";
                case "originality_notice": return GameConstants.OriginalityNotice;
                case "resume": return "Resume";
                case "menu": return "‹ Menu";
                case "hint": return "Hint ?";
                case "back": return "Back";
                case "understood": return "Understood";
                case "settings": return "SETTINGS";
                case "credits": return "CREDITS";
                case "chapters": return "Chapters  1 - 5";
                case "continue": return "Continue Journey";
                case "begin": return "Begin Journey";
                case "new_journey": return "New Journey";
                case "saved": return "Saved journey: ";
                case "locked": return "Locked";
                case "complete": return "Complete";
                case "language": return "Language";
                case "language_ar": return "العربية";
                case "language_en": return "English";
                case "music": return "Music";
                case "sfx": return "SFX";
                case "ambience": return "Ambience";
                case "hint_mode": return "Hint Mode";
                case "gentle_hint": return "GENTLE HINT";
                case "hint_off": return "Hint Mode is turned off in Settings.";
                case "examine": return "Examine";
                case "lift_board": return "Lift the board";
                case "open_drawer": return "Open the drawer";
                case "search_shelf": return "Search the shelf";
                case "read_note": return "Read the note";
                case "enter_next": return "Enter next room";
                case "back_room": return "Back to room";
                case "room_look": return "Look closely. Real objects hidden in the room hold the answer.";
                case "room_open": return "The door stands open. Tap it to step through.";
                case "board_lifted": return "The board is already lifted.";
                case "drawer_open": return "The drawer is already open.";
                case "dust": return "Only dust remains.";
                case "jammed": return "The drawer is jammed. Something small could release it.";
                case "found": return "You found {0}.";
                case "inside": return "Inside: {0}.";
                case "picked": return "You picked up {0}.";
                case "note_marks": return "The note marks read: {0}.";
                case "door_socket": return "A three-ring mechanism is set into the door.";
                case "door_dials": return "Turn the three rings to match the note: {0}.";
                case "door_fit": return "Fit the assembly into the door, then turn the three rings.";
                case "unlocked": return "The lock gives way. The door is open.";
                case "ring_click": return "A ring clicks into place. Others still wait.";
                case "nothing_selected": return "Nothing selected.";
                case "no_fit": return "{0} and {1} do not fit together.";
                case "assembled": return "You assembled the {0}. Use it on the door.";
                case "hint_general": return "Look at the floor, the drawer and the shelf. In a close-up, objects can be lifted or opened.";
                case "hint_assembly": return "Use the small found object on the drawer, then combine the two pieces in your inventory.";
                case "hint_code": return "Read the torn note. Its three marks match the three door rings.";
                case "hint_assembly_final": return "Use the assembly on the door and turn the rings until all three marks match.";
                case "hint_code_final": return "The ring marks are {0}. Set the door to that order.";
                case "room": return "Room {0:00}";
                case "rooms": return " / {0} rooms";
                case "chapter_complete": return "CHAPTER {0} COMPLETE";
                case "stage_complete": return "Room {0} is behind you. The next door is open.";
                case "finale": return "GRAND SYNTHESIS";
                case "paused": return "PAUSED";
                case "saved_progress": return "Your journey is saved automatically.";
                case "next_room": return "Next Room";
                case "next_chapter": return "Enter Next Chapter";
                case "return_menu": return "Return to Menu";
                case "developer": return "Developer: Nasser\nCreator: Nasser\nDesigner: Nasser";
                case "creator": return "Creator & Designer: Nasser";
                default: return key;
            }
        }

        public static string F(string key, params object[] args)
        {
            string value = T(key);
            if (args == null || args.Length == 0) return value;
            try { return string.Format(value, args); }
            catch (System.FormatException) { return value; }
        }

        public static string Chapter(int index)
        {
            int i = UnityEngine.Mathf.Clamp(index, 0, GameConstants.ChapterCount - 1);
            if (!IsArabic) return GameConstants.ChapterTitles[i];
            switch (i)
            {
                case 0: return "الاستيقاظ وصدى الجذور";
                case 1: return "المد والجزر وأحجار التناغم";
                case 2: return "مرآة الغروب والرموز الفلكية";
                case 3: return "المظلة المكسورة ونول الزمن";
                default: return "الملجأ الأخير والاتحاد الأعظم";
            }
        }

        public static string RoomTitle(int chapter, int room)
        {
            return F("room", room + 1) + " · " + Chapter(chapter);
        }

        public static string ItemName(string id)
        {
            if (!IsArabic) return RoomGenerator.ItemName(id);
            switch (id)
            {
                case "key": return "مفتاح نحاسي";
                case "gear": return "ترس مسنّن";
                case "note": return "ورقة مطوية";
                case "candle": return "شمعة شمعية";
                case "lens": return "عدسة شفافة";
                case "coin": return "عملة قديمة";
                case "lever": return "رافعة حديدية";
                case "bottle": return "قارورة زجاجية";
                case "map": return "خريطة يدوية";
                case "flower": return "زهرة مجففة";
                case "crystal": return "شظية بلورية";
                case "screw": return "برغي فضي";
                case "rope": return "حبل مضفور";
                case "clock": return "ساعة جيب";
                case "mirror": return "مرآة مصقولة";
                case "seed": return "بذرة هادئة";
                case "assembly": return "مكوّن مركّب";
                default: return "شيء غريب";
            }
        }

        public static string ItemDescription(string id)
        {
            if (!IsArabic) return RoomGenerator.ItemDescription(id);
            switch (id)
            {
                case "key": return "مفتاح نحاسي صغير، ما زال دافئاً.";
                case "gear": return "أسنانه تناسب آلية أكبر.";
                case "note": return "ورقة باهتة تحمل ثلاث علامات مرسومة بعناية.";
                case "candle": return "تفوح منها رائحة خشب الأرز.";
                case "lens": return "ترى من خلالها علامات مخفية.";
                case "coin": return "على وجهيها نفس شعار الجذر.";
                case "lever": return "ستحرّك شيئاً عنيداً.";
                case "bottle": return "يتماهى داخل الزجاج ضوء خفيف.";
                case "map": return "الممرات مرسومة بخط يدوي دقيق.";
                case "flower": return "كُبست حتى جفّت، لكن لونها بقي.";
                case "crystal": return "تهمس إذا أمسكتها بثبات.";
                case "screw": return "صُنعت لفتحة واحدة بعينها.";
                case "rope": return "قوية، وفي طرفها عقدة.";
                case "clock": return "عقرباها متوقفان على نفس الساعة.";
                case "mirror": return "تعكس غرفة ليست هذه تماماً.";
                case "seed": return "خفيفة، كأنها تنتظر التراب.";
                case "assembly": return "قطعتان تحرّكان معاً. يبدو مكتملاً.";
                default: return "شيء قد يهمّ في مكان ما.";
            }
        }
    }
}
