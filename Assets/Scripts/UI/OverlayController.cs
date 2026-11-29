using System;
using RootedEchoes.Core;
using UnityEngine;
using UnityEngine.UI;

namespace RootedEchoes.UI
{
    /// <summary>Pause, stage, chapter and finale overlays with progress and credits.</summary>
    public sealed class OverlayController : MonoBehaviour
    {
        public Action OnResume;
        public Action OnMenu;
        public Action OnNext;

        private Text title;
        private Text body;
        private Button resume;
        private Button menu;
        private Button next;

        public void Setup(RectTransform root)
        {
            UiFactory.CreateImage(root, "Dim", new Color(0.01f, 0.02f, 0.025f, 0.82f), null, true);

            Image card = UiFactory.CreatePanel(root, "Card", new Color(0.08f, 0.12f, 0.13f, 0.98f));
            card.rectTransform.anchorMin = card.rectTransform.anchorMax = new Vector2(0.5f, 0.5f);
            card.rectTransform.sizeDelta = new Vector2(1000f, 820f);
            card.rectTransform.anchoredPosition = Vector2.zero;

            title = UiFactory.CreateText(card.transform, "Title", string.Empty, 56, GameConstants.Gold,
                TextAnchor.MiddleCenter, FontStyle.Bold);
            title.rectTransform.anchorMin = new Vector2(0f, 0.72f);
            title.rectTransform.anchorMax = new Vector2(1f, 0.94f);
            title.rectTransform.offsetMin = title.rectTransform.offsetMax = Vector2.zero;

            body = UiFactory.CreateText(card.transform, "Body", string.Empty, 34, GameConstants.Paper);
            body.rectTransform.anchorMin = new Vector2(0.08f, 0.34f);
            body.rectTransform.anchorMax = new Vector2(0.92f, 0.72f);
            body.rectTransform.offsetMin = body.rectTransform.offsetMax = Vector2.zero;

            resume = UiFactory.CreateButton(card.transform, "Resume", "Resume", () => OnResume?.Invoke(),
                new Color(0.24f, 0.36f, 0.32f, 0.96f), new Vector2(620f, 92f),
                new Vector2(0f, 0.22f), new Vector2(0.5f, 0.22f), 34);

            next = UiFactory.CreateButton(card.transform, "Next", "Continue", () => OnNext?.Invoke(),
                new Color(0.76f, 0.65f, 0.40f, 0.96f), new Vector2(620f, 92f),
                new Vector2(0f, 0.11f), new Vector2(0.5f, 0.11f), 34);

            menu = UiFactory.CreateButton(card.transform, "Menu", "Menu", () => OnMenu?.Invoke(),
                new Color(0.26f, 0.28f, 0.32f, 0.96f), new Vector2(620f, 92f),
                new Vector2(0f, 0.05f), new Vector2(0.5f, 0.05f), 34);

            gameObject.SetActive(false);
        }

        private void Configure(string heading, string text, string nextLabel, bool showResume, bool showNext)
        {
            title.text = heading;
            body.text = text + "\n\n" + GameConstants.CreditsLine2 + "\n© Nasser";
            resume.gameObject.SetActive(showResume);

            if (string.IsNullOrEmpty(nextLabel))
                next.gameObject.SetActive(false);
            else
            {
                next.gameObject.SetActive(showNext);
                Text label = next.GetComponentInChildren<Text>();
                if (label != null) label.text = nextLabel;
            }

            gameObject.SetActive(true);
        }

        public void ShowPause(string progress)
        {
            Configure("PAUSED", "Your journey is saved automatically.\n\n" + progress, string.Empty, true, false);
        }

        public void ShowStageComplete(int stage, string progress)
        {
            Configure("ROOM CLEARED", "Room " + (stage + 1) + " is behind you. The next door is open.\n\n" + progress,
                "Next Room", false, true);
        }

        public void ShowChapterComplete(int chapter, string progress)
        {
            Configure("CHAPTER " + (chapter + 1) + " COMPLETE",
                GameConstants.ChapterTitles[chapter] + "\n\nThe sanctuary remembers your patience.\n\n" + progress,
                "Enter Next Chapter", false, true);
        }

        public void ShowFinale(string progress)
        {
            Configure("GRAND SYNTHESIS",
                "All five echoes answer. The garden is awake.\n\nThank you for walking slowly.\n\n" + progress,
                "Return to Menu", false, true);
        }

        public void Hide()
        {
            gameObject.SetActive(false);
        }
    }
}
