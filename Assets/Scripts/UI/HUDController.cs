using System;
using RootedEchoes.Core;
using UnityEngine;
using UnityEngine.UI;

namespace RootedEchoes.UI
{
    /// <summary>Minimal edge-safe HUD; the puzzle artwork stays the focus.</summary>
    public sealed class HUDController : MonoBehaviour
    {
        public Action OnPause;
        public Action OnReset;
        public Action OnHint;
        public Action OnMute;

        private Text info;

        public void Setup(RectTransform root)
        {
            Color glass = new Color(0.05f, 0.08f, 0.09f, 0.86f);
            Color edge = GameConstants.Gold;

            RectTransform topLeft = UiFactory.Centered(root, "HudTopLeft", new Vector2(96f, 96f), Vector2.zero);
            topLeft.anchorMin = topLeft.anchorMax = new Vector2(0f, 1f);
            topLeft.pivot = new Vector2(0f, 1f);
            topLeft.anchoredPosition = new Vector2(34f, -34f);
            UiFactory.CreateButton(topLeft, "Pause", "II", () => OnPause?.Invoke(),
                glass, new Vector2(96f, 96f), Vector2.zero, new Vector2(0.5f, 0.5f), 46);

            RectTransform topRight = UiFactory.Centered(root, "HudTopRight", new Vector2(360f, 96f), Vector2.zero);
            topRight.anchorMin = topRight.anchorMax = new Vector2(1f, 1f);
            topRight.pivot = new Vector2(1f, 1f);
            topRight.anchoredPosition = new Vector2(-34f, -34f);

            UiFactory.CreateButton(topRight, "Mute", "M", () => OnMute?.Invoke(),
                glass, new Vector2(96f, 96f), new Vector2(-132f, 0f), new Vector2(0.5f, 0.5f), 42);
            UiFactory.CreateButton(topRight, "Reset", "R", () => OnReset?.Invoke(),
                glass, new Vector2(96f, 96f), new Vector2(0f, 0f), new Vector2(0.5f, 0.5f), 42);
            UiFactory.CreateButton(topRight, "Hint", "?", () => OnHint?.Invoke(),
                new Color(edge.r * 0.42f, edge.g * 0.42f, edge.b * 0.42f, 0.94f),
                new Vector2(96f, 96f), new Vector2(132f, 0f), new Vector2(0.5f, 0.5f), 48);

            RectTransform bottom = UiFactory.Centered(root, "HudBottom", new Vector2(900f, 100f), Vector2.zero);
            bottom.anchorMin = bottom.anchorMax = new Vector2(0.5f, 0f);
            bottom.anchoredPosition = new Vector2(0f, 42f);
            info = UiFactory.CreateText(bottom, "Info", string.Empty, 28, GameConstants.MutedPaper);
        }

        public void SetInfo(string chapterTitle, int stage, int stageCount)
        {
            if (info != null)
                info.text = chapterTitle + "   ·   Puzzle " + (stage + 1) + " / " + stageCount + "   ·   © Nasser";
        }
    }
}
