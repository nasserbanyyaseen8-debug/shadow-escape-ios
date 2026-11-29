using System;
using UnityEngine;
using UnityEngine.UI;

namespace DreamEscape
{
    public static class Theme
    {
        public static readonly Color Deep = new Color(0.035f, 0.055f, 0.060f, 1f);
        public static readonly Color Panel = new Color(0.11f, 0.15f, 0.155f, 0.94f);
        public static readonly Color PanelLight = new Color(0.19f, 0.24f, 0.24f, 0.96f);
        public static readonly Color Mint = new Color(0.66f, 0.85f, 0.76f, 1f);
        public static readonly Color Gold = new Color(0.91f, 0.79f, 0.50f, 1f);
        public static readonly Color Cream = new Color(0.92f, 0.92f, 0.86f, 1f);
        public static readonly Color Line = new Color(0.70f, 0.84f, 0.76f, 0.42f);
        public static readonly Color Danger = new Color(0.55f, 0.22f, 0.24f, 0.96f);
    }

    public static class Ui
    {
        private static Font font;

        public static Font Font
        {
            get
            {
                if (font != null) return font;
                font = Resources.Load<Font>("Fonts/NotoSansArabic-Regular");
                if (font == null) font = Resources.Load<Font>("Fonts/NotoSansArabic");
                if (font == null)
                {
                    try { font = Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf"); }
                    catch { font = null; }
                }
                if (font == null)
                {
                    try { font = Resources.GetBuiltinResource<Font>("Arial.ttf"); }
                    catch { font = null; }
                }
                return font;
            }
        }

        public static RectTransform Rect(string name, Transform parent, Vector2 position, Vector2 size)
        {
            GameObject go = new GameObject(name, typeof(RectTransform));
            go.transform.SetParent(parent, false);
            RectTransform rt = (RectTransform)go.transform;
            rt.anchorMin = new Vector2(0.5f, 0.5f);
            rt.anchorMax = new Vector2(0.5f, 0.5f);
            rt.pivot = new Vector2(0.5f, 0.5f);
            rt.anchoredPosition = position;
            rt.sizeDelta = size;
            return rt;
        }

        public static RectTransform Stretch(string name, Transform parent)
        {
            GameObject go = new GameObject(name, typeof(RectTransform));
            go.transform.SetParent(parent, false);
            RectTransform rt = (RectTransform)go.transform;
            rt.anchorMin = Vector2.zero;
            rt.anchorMax = Vector2.one;
            rt.offsetMin = Vector2.zero;
            rt.offsetMax = Vector2.zero;
            return rt;
        }

        public static Image Panel(Transform parent, string name, Color color, Vector2 position, Vector2 size)
        {
            RectTransform rt = Rect(name, parent, position, size);
            Image img = rt.gameObject.AddComponent<Image>();
            img.color = color;
            return img;
        }

        public static Image StretchPanel(Transform parent, string name, Color color)
        {
            RectTransform rt = Stretch(name, parent);
            Image img = rt.gameObject.AddComponent<Image>();
            img.color = color;
            return img;
        }

        public static void Background(Transform parent)
        {
            Image bg = StretchPanel(parent, "Background", Color.white);
            Sprite sprite = Resources.Load<Sprite>("Background");
            if (sprite != null) bg.sprite = sprite;
            bg.type = Image.Type.Simple;
            bg.preserveAspect = false;
            Image shade = StretchPanel(parent, "Shade", new Color(0, 0, 0, 0.34f));
            shade.transform.SetAsLastSibling();
        }

        public static Text Label(Transform parent, string text, int size, Color color,
            Vector2 position, Vector2 dimensions, TextAnchor align = TextAnchor.MiddleCenter,
            FontStyle style = FontStyle.Normal)
        {
            RectTransform rt = Rect("Text", parent, position, dimensions);
            Text label = rt.gameObject.AddComponent<Text>();
            label.font = Font;
            label.text = text;
            label.fontSize = size;
            label.color = color;
            label.alignment = align;
            label.fontStyle = style;
            label.horizontalOverflow = HorizontalWrapMode.Wrap;
            label.verticalOverflow = VerticalWrapMode.Overflow;
            label.raycastTarget = false;
            return label;
        }

        public static Text StretchLabel(Transform parent, string text, int size, Color color,
            TextAnchor align = TextAnchor.MiddleCenter, FontStyle style = FontStyle.Normal)
        {
            RectTransform rt = Stretch("Text", parent);
            Text label = rt.gameObject.AddComponent<Text>();
            label.font = Font;
            label.text = text;
            label.fontSize = size;
            label.color = color;
            label.alignment = align;
            label.fontStyle = style;
            label.horizontalOverflow = HorizontalWrapMode.Wrap;
            label.verticalOverflow = VerticalWrapMode.Overflow;
            label.raycastTarget = false;
            return label;
        }

        public static Button Button(Transform parent, string text, Vector2 position, Vector2 size,
            Action action, Color? background = null, Color? foreground = null, int fontSize = 24,
            FontStyle style = FontStyle.Bold)
        {
            RectTransform rt = Rect("Button", parent, position, size);
            Image img = rt.gameObject.AddComponent<Image>();
            img.color = background ?? Theme.Mint;
            Button button = rt.gameObject.AddComponent<Button>();
            button.targetGraphic = img;
            ColorBlock cb = button.colors;
            cb.normalColor = Color.white;
            cb.highlightedColor = new Color(1.12f, 1.12f, 1.12f, 1f);
            cb.pressedColor = new Color(0.76f, 0.80f, 0.78f, 1f);
            cb.disabledColor = new Color(0.36f, 0.38f, 0.38f, 0.72f);
            cb.colorMultiplier = 1f;
            button.colors = cb;
            if (action != null) button.onClick.AddListener(delegate { action(); });
            Text label = StretchLabel(rt, text, fontSize, foreground ?? Theme.Deep, TextAnchor.MiddleCenter, style);
            label.rectTransform.offsetMin = new Vector2(8, 4);
            label.rectTransform.offsetMax = new Vector2(-8, -4);
            return button;
        }

        public static Button SecondaryButton(Transform parent, string text, Vector2 position, Vector2 size, Action action, int fontSize = 22)
        {
            return Button(parent, text, position, size, action, Theme.PanelLight, Theme.Cream, fontSize);
        }

        public static ScrollRect Scroll(Transform parent, string name, Vector2 position, Vector2 size,
            int columns, Vector2 cellSize, Vector2 spacing)
        {
            RectTransform root = Rect(name, parent, position, size);
            Image rootImg = root.gameObject.AddComponent<Image>();
            rootImg.color = new Color(0, 0, 0, 0.12f);

            RectTransform viewport = Stretch("Viewport", root);
            Image viewportImg = viewport.gameObject.AddComponent<Image>();
            viewportImg.color = new Color(1, 1, 1, 0.025f);
            Mask mask = viewport.gameObject.AddComponent<Mask>();
            mask.showMaskGraphic = false;

            RectTransform content = new GameObject("Content", typeof(RectTransform)).GetComponent<RectTransform>();
            content.SetParent(viewport, false);
            content.anchorMin = new Vector2(0, 1);
            content.anchorMax = new Vector2(1, 1);
            content.pivot = new Vector2(0.5f, 1f);
            content.anchoredPosition = Vector2.zero;
            content.sizeDelta = Vector2.zero;

            GridLayoutGroup grid = content.gameObject.AddComponent<GridLayoutGroup>();
            grid.cellSize = cellSize;
            grid.spacing = spacing;
            grid.constraint = GridLayoutGroup.Constraint.FixedColumnCount;
            grid.constraintCount = columns;
            grid.childAlignment = TextAnchor.UpperCenter;

            ContentSizeFitter fitter = content.gameObject.AddComponent<ContentSizeFitter>();
            fitter.horizontalFit = ContentSizeFitter.FitMode.Unconstrained;
            fitter.verticalFit = ContentSizeFitter.FitMode.PreferredSize;

            ScrollRect scroll = root.gameObject.AddComponent<ScrollRect>();
            scroll.viewport = viewport;
            scroll.content = content;
            scroll.horizontal = false;
            scroll.vertical = true;
            scroll.movementType = ScrollRect.MovementType.Clamped;
            scroll.scrollSensitivity = 28f;
            return scroll;
        }

        public static void Clear(Transform parent)
        {
            for (int i = parent.childCount - 1; i >= 0; i--)
                UnityEngine.Object.Destroy(parent.GetChild(i).gameObject);
        }
    }
}
