using System;
using RootedEchoes.Core;
using UnityEngine;
using UnityEngine.UI;

namespace RootedEchoes.UI
{
    /// <summary>Full-screen native main menu. No web view, no browser chrome.</summary>
    public sealed class MainMenuController : MonoBehaviour
    {
        public Action OnContinue;
        public Action OnNewJourney;
        public Action OnChapters;
        public Action OnSettings;
        public Action OnCredits;

        private Text progress;
        private Button continueButton;

        public void Setup(RectTransform root)
        {
            Image panel = UiFactory.CreateImage(root, "MenuVeil", new Color(0.02f, 0.04f, 0.05f, 0.22f));
            panel.raycastTarget = false;

            RectTransform titleArea = UiFactory.Centered(root, "TitleArea", new Vector2(940f, 420f), new Vector2(0f, 610f));
            Text title = UiFactory.CreateText(titleArea, "Title", "ROOTED ECHOES", 84, GameConstants.Paper,
                TextAnchor.MiddleCenter, FontStyle.Bold);
            title.rectTransform.anchorMin = new Vector2(0f, 0.45f);
            title.rectTransform.anchorMax = new Vector2(1f, 1f);
            title.rectTransform.offsetMin = title.rectTransform.offsetMax = Vector2.zero;

            Text subtitle = UiFactory.CreateText(titleArea, "Subtitle", "A PUZZLE DREAM", 36, GameConstants.Gold);
            subtitle.rectTransform.anchorMin = new Vector2(0f, 0.18f);
            subtitle.rectTransform.anchorMax = new Vector2(1f, 0.45f);
            subtitle.rectTransform.offsetMin = subtitle.rectTransform.offsetMax = Vector2.zero;

            Text author = UiFactory.CreateText(titleArea, "Author", "© Nasser", 28, GameConstants.MutedPaper);
            author.rectTransform.anchorMin = new Vector2(0f, 0f);
            author.rectTransform.anchorMax = new Vector2(1f, 0.18f);
            author.rectTransform.offsetMin = author.rectTransform.offsetMax = Vector2.zero;

            continueButton = UiFactory.CreateButton(root, "Continue", "Continue Journey",
                () => OnContinue?.Invoke(), new Color(0.78f, 0.70f, 0.48f, 0.96f),
                new Vector2(620f, 118f), new Vector2(0f, 185f), new Vector2(0.5f, 0.5f));

            UiFactory.CreateButton(root, "NewJourney", "New Journey",
                () => OnNewJourney?.Invoke(), new Color(0.24f, 0.38f, 0.34f, 0.94f),
                new Vector2(620f, 108f), new Vector2(0f, 40f), new Vector2(0.5f, 0.5f));

            UiFactory.CreateButton(root, "Chapters", "Chapters  1 - 5",
                () => OnChapters?.Invoke(), new Color(0.20f, 0.29f, 0.34f, 0.94f),
                new Vector2(620f, 108f), new Vector2(0f, -92f), new Vector2(0.5f, 0.5f));

            UiFactory.CreateButton(root, "Settings", "Settings",
                () => OnSettings?.Invoke(), new Color(0.22f, 0.24f, 0.30f, 0.94f),
                new Vector2(620f, 108f), new Vector2(0f, -224f), new Vector2(0.5f, 0.5f));

            UiFactory.CreateButton(root, "Credits", "Credits  (© Nasser)",
                () => OnCredits?.Invoke(), new Color(0.30f, 0.24f, 0.28f, 0.94f),
                new Vector2(620f, 108f), new Vector2(0f, -356f), new Vector2(0.5f, 0.5f));

            RectTransform footer = UiFactory.Centered(root, "Footer", new Vector2(900f, 130f), new Vector2(0f, -640f));
            progress = UiFactory.CreateText(footer, "Progress", string.Empty, 28, GameConstants.MutedPaper);

            Text rights = UiFactory.CreateText(root.gameObject.transform, "RightsLine",
                GameConstants.CreditsLine1, 24, new Color(0.62f, 0.66f, 0.63f, 0.8f));
            rights.rectTransform.anchorMin = rights.rectTransform.anchorMax = new Vector2(0.5f, 0f);
            rights.rectTransform.sizeDelta = new Vector2(900f, 70f);
            rights.rectTransform.anchoredPosition = new Vector2(0f, 34f);

            Refresh();
        }

        public void Refresh()
        {
            if (progress != null)
                progress.text = "Saved journey: " + new CampaignManager().ProgressLabel();

            if (continueButton != null)
                continueButton.interactable = SaveManager.HasJourney();
        }
    }
}
