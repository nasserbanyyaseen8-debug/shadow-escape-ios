using System;
using RootedEchoes.Art;
using RootedEchoes.Core;
using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.UI;

namespace RootedEchoes.UI
{
    /// <summary>Shared uGUI construction helpers. All controls are native UI, never web widgets.</summary>
    public static class UiFactory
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
                    catch (Exception) { font = Resources.GetBuiltinResource<Font>("Arial.ttf"); }
                }
                return font;
            }
        }

        public static Canvas CreateCanvas(string name, int sortingOrder = 0)
        {
            GameObject go = new GameObject(name, typeof(Canvas), typeof(CanvasScaler), typeof(GraphicRaycaster));
            Canvas canvas = go.GetComponent<Canvas>();
            canvas.renderMode = RenderMode.ScreenSpaceOverlay;
            canvas.sortingOrder = sortingOrder;

            CanvasScaler scaler = go.GetComponent<CanvasScaler>();
            scaler.uiScaleMode = CanvasScaler.ScaleMode.ScaleWithScreenSize;
            scaler.referenceResolution = new Vector2(1920f, 1080f);
            scaler.screenMatchMode = CanvasScaler.ScreenMatchMode.MatchWidthOrHeight;
            scaler.matchWidthOrHeight = 0.5f;

            return canvas;
        }

        public static RectTransform CreateRect(Transform parent, string name,
            Vector2 anchorMin, Vector2 anchorMax, Vector2 offsetMin, Vector2 offsetMax)
        {
            GameObject go = new GameObject(name, typeof(RectTransform));
            RectTransform rt = go.GetComponent<RectTransform>();
            rt.SetParent(parent, false);
            rt.anchorMin = anchorMin;
            rt.anchorMax = anchorMax;
            rt.offsetMin = offsetMin;
            rt.offsetMax = offsetMax;
            return rt;
        }

        public static RectTransform Stretch(Transform parent, string name, float left = 0f, float bottom = 0f,
            float right = 0f, float top = 0f)
        {
            return CreateRect(parent, name, Vector2.zero, Vector2.one,
                new Vector2(left, bottom), new Vector2(-right, -top));
        }

        /// <summary>Stretch an existing RectTransform instead of adding an empty child.
        /// Graphic components live on that same RectTransform, so this is what
        /// actually makes images and text fill their container.</summary>
        public static void Fill(RectTransform rect, float left = 0f, float bottom = 0f,
            float right = 0f, float top = 0f)
        {
            if (rect == null) return;
            rect.anchorMin = Vector2.zero;
            rect.anchorMax = Vector2.one;
            rect.offsetMin = new Vector2(left, bottom);
            rect.offsetMax = new Vector2(-right, -top);
        }

        public static RectTransform Centered(Transform parent, string name, Vector2 size, Vector2 position)
        {
            RectTransform rt = CreateRect(parent, name, new Vector2(0.5f, 0.5f), new Vector2(0.5f, 0.5f),
                Vector2.zero, Vector2.zero);
            rt.sizeDelta = size;
            rt.anchoredPosition = position;
            return rt;
        }

        public static Image CreateImage(Transform parent, string name, Color color, Sprite sprite = null,
            bool raycast = false)
        {
            GameObject go = new GameObject(name, typeof(RectTransform), typeof(CanvasRenderer), typeof(Image));
            Image image = go.GetComponent<Image>();
            image.color = color;
            image.raycastTarget = raycast;
            if (sprite != null) image.sprite = sprite;
            Fill(image.rectTransform);
            return image;
        }

        public static Image CreatePanel(Transform parent, string name, Color color, float radius = 28f)
        {
            Sprite sprite = ProceduralArtFactory.RoundedRect("panel-" + radius, Color.white, 96, radius);
            Image image = CreateImage(parent, name, color, sprite, true);
            image.type = Image.Type.Sliced;
            return image;
        }

        public static Text CreateText(Transform parent, string name, string value, int size, Color color,
            TextAnchor alignment = TextAnchor.MiddleCenter, FontStyle style = FontStyle.Normal)
        {
            GameObject go = new GameObject(name, typeof(RectTransform), typeof(CanvasRenderer), typeof(Text));
            Text text = go.GetComponent<Text>();
            text.font = Font;
            text.text = value;
            text.fontSize = size;
            text.color = color;
            text.alignment = alignment;
            text.fontStyle = style;
            text.horizontalOverflow = HorizontalWrapMode.Wrap;
            text.verticalOverflow = VerticalWrapMode.Truncate;
            text.raycastTarget = false;
            Fill(text.rectTransform);
            return text;
        }

        public static Button CreateButton(Transform parent, string name, string label, Action onClick,
            Color color, Vector2 size, Vector2 anchoredPosition, Vector2 anchor, int fontSize = 38)
        {
            RectTransform root = Centered(parent, name, size, Vector2.zero);
            root.anchorMin = root.anchorMax = anchor;
            root.anchoredPosition = anchoredPosition;

            Sprite sprite = ProceduralArtFactory.RoundedRect("button", Color.white, 96, 20f);
            Image image = CreateImage(root, "Face", color, sprite, true);
            image.type = Image.Type.Sliced;

            Button button = root.gameObject.AddComponent<Button>();
            button.targetGraphic = image;
            button.transition = Selectable.Transition.ColorTint;
            ColorBlock colors = button.colors;
            colors.normalColor = Color.white;
            colors.highlightedColor = new Color(1.12f, 1.12f, 1.12f, 1f);
            colors.pressedColor = new Color(0.78f, 0.82f, 0.78f, 1f);
            colors.disabledColor = new Color(0.45f, 0.45f, 0.45f, 0.55f);
            colors.colorMultiplier = 1f;
            button.colors = colors;

            Text text = CreateText(root, "Label", label, fontSize, GameConstants.DeepInk);
            Fill(text.rectTransform, 14f, 6f, 14f, 6f);

            TactileButton tactile = root.gameObject.AddComponent<TactileButton>();
            tactile.target = root;

            if (onClick != null) button.onClick.AddListener(() => onClick());
            return button;
        }

        public static Slider CreateSlider(Transform parent, string name, float value, Action<float> onChange,
            Color fillColor)
        {
            RectTransform root = Centered(parent, name, new Vector2(520f, 46f), Vector2.zero);

            Sprite rounded = ProceduralArtFactory.RoundedRect("slider", Color.white, 96, 18f);
            Image background = CreateImage(root, "Background", new Color(0.08f, 0.11f, 0.13f, 0.85f), rounded, true);
            background.type = Image.Type.Sliced;
            Fill(background.rectTransform, 0f, 14f, 0f, 14f);

            Image fill = CreateImage(background.transform, "Fill", fillColor, rounded, false);
            fill.type = Image.Type.Sliced;
            fill.rectTransform.anchorMin = Vector2.zero;
            fill.rectTransform.anchorMax = new Vector2(value, 1f);
            fill.rectTransform.offsetMin = fill.rectTransform.offsetMax = Vector2.zero;

            RectTransform handleArea = Stretch(root, "Handle Slide Area", 14f, 0f, 14f, 0f);
            Image handle = CreateImage(handleArea, "Handle", GameConstants.Paper,
                ProceduralArtFactory.Circle("slider-handle", Color.white), true);
            handle.rectTransform.sizeDelta = new Vector2(38f, 38f);

            Slider slider = root.gameObject.AddComponent<Slider>();
            slider.minValue = 0f;
            slider.maxValue = 1f;
            slider.wholeNumbers = false;
            slider.value = value;
            slider.fillRect = fill.rectTransform;
            slider.handleRect = handle.rectTransform;
            slider.targetGraphic = handle;
            slider.direction = Slider.Direction.LeftToRight;
            if (onChange != null) slider.onValueChanged.AddListener(v => onChange(v));
            return slider;
        }

        public static Toggle CreateToggle(Transform parent, string name, bool value, Action<bool> onChange, Color color)
        {
            RectTransform root = Centered(parent, name, new Vector2(520f, 56f), Vector2.zero);

            Image background = CreateImage(root, "Background", new Color(0.08f, 0.11f, 0.13f, 0.85f),
                ProceduralArtFactory.RoundedRect("toggle-bg", Color.white, 96, 14f), true);
            background.rectTransform.sizeDelta = new Vector2(54f, 54f);
            background.rectTransform.anchorMin = background.rectTransform.anchorMax = new Vector2(0f, 0.5f);
            background.rectTransform.pivot = new Vector2(0f, 0.5f);
            background.rectTransform.anchoredPosition = Vector2.zero;

            Image check = CreateImage(background.transform, "Check", color,
                ProceduralArtFactory.Diamond("toggle-check", Color.white), false);
            Fill(check.rectTransform, 12f, 12f, 12f, 12f);

            Text label = CreateText(root, "Label", name, 32, GameConstants.Paper, TextAnchor.MiddleLeft);
            label.rectTransform.anchorMin = label.rectTransform.anchorMax = new Vector2(0f, 0.5f);
            label.rectTransform.pivot = new Vector2(0f, 0.5f);
            label.rectTransform.sizeDelta = new Vector2(440f, 56f);
            label.rectTransform.anchoredPosition = new Vector2(70f, 0f);

            Toggle toggle = root.gameObject.AddComponent<Toggle>();
            toggle.isOn = value;
            toggle.graphic = check;
            toggle.targetGraphic = background;
            if (onChange != null) toggle.onValueChanged.AddListener(v => onChange(v));
            return toggle;
        }
    }

    /// <summary>Small press animation plus original tap feedback for every uGUI button.</summary>
    public sealed class TactileButton : MonoBehaviour, IPointerDownHandler, IPointerUpHandler, IPointerClickHandler
    {
        public RectTransform target;
        private Vector3 desired = Vector3.one;

        private void Awake()
        {
            if (target == null) target = GetComponent<RectTransform>();
        }

        private void Update()
        {
            if (target == null) return;
            target.localScale = Vector3.Lerp(target.localScale, desired, Mathf.Clamp01(Time.unscaledDeltaTime * 18f));
        }

        public void OnPointerDown(PointerEventData eventData)
        {
            desired = Vector3.one * 0.94f;
        }

        public void OnPointerUp(PointerEventData eventData)
        {
            desired = Vector3.one;
        }

        public void OnPointerClick(PointerEventData eventData)
        {
            desired = Vector3.one;
            if (AudioController.Instance != null) AudioController.Instance.Tactile("tap");
        }
    }
}
