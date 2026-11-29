using UnityEngine;

namespace RootedEchoes.Core
{
    /// <summary>
    /// Keeps every native UI element inside the real iOS safe area (notch,
    /// Dynamic Island, rounded corners) while the artwork itself stays full-bleed.
    /// Attach to a full-stretch RectTransform beneath the Canvas.
    /// </summary>
    [RequireComponent(typeof(RectTransform))]
    public sealed class SafeAreaHandler : MonoBehaviour
    {
        private RectTransform rect;
        private Vector2Int lastScreen = Vector2Int.zero;
        private Rect lastSafe;

        private void Awake()
        {
            rect = GetComponent<RectTransform>();
            Apply();
        }

        private void OnEnable()
        {
            if (rect == null) rect = GetComponent<RectTransform>();
            Apply();
        }

        private void OnRectTransformDimensionsChange()
        {
            Apply();
        }

        private void Update()
        {
            if (Screen.width != lastScreen.x || Screen.height != lastScreen.y)
                Apply();
        }

        public void Apply()
        {
            if (rect == null) rect = GetComponent<RectTransform>();
            if (rect == null) return;

            Rect safe = Screen.safeArea;
            if (safe.width <= 0f || safe.height <= 0f)
                safe = new Rect(0f, 0f, Screen.width, Screen.height);

            if (Screen.width <= 0 || Screen.height <= 0) return;
            if (safe == lastSafe && lastScreen.x == Screen.width && lastScreen.y == Screen.height) return;

            lastSafe = safe;
            lastScreen = new Vector2Int(Screen.width, Screen.height);

            Vector2 min = safe.position;
            Vector2 max = safe.position + safe.size;

            rect.anchorMin = new Vector2(min.x / Screen.width, min.y / Screen.height);
            rect.anchorMax = new Vector2(max.x / Screen.width, max.y / Screen.height);
            rect.offsetMin = Vector2.zero;
            rect.offsetMax = Vector2.zero;
        }
    }
}
