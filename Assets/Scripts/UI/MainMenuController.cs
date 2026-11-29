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
            for (int i = root.childCount - 1; i >= 0; i--)
                Destroy(root.GetChild(i).gameObject);

            Image panel = UiFactory.CreateImage(root, "MenuVeil", new Color(0.02f, 0.04f, 0.05f, 0.22f));
            panel.raycastTarget = false;

            // Landscape layout: title on top, five compact rows, footer inside
            // the 1080px-tall reference frame.
            RectTransform titleArea = UiFactory.Centered(root, "TitleArea", new Vector2(1100f, 300f), new Vector2(0f, 350f));
            Text title = UiFactory.CreateText(titleArea, "Title", Localization.T("game_title"), 76, GameConstants.Paper,
                TextAnchor.MiddleCenter, FontStyle.Bold);
            title.rectTransform.anchorMin = new Vector2(0f, 0.48f);
            title.rectTransform.anchorMax = new Vector2(1f, 1f);
            title.rectTransform.offsetMin = title.rectTransform.offsetMax = Vector2.zero;

            Text subtitle = UiFactory.CreateText(titleArea, "Subtitle", Localization.T("game_subtitle"), 32, GameConstants.Gold);
            subtitle.rectTransform.anchorMin = new Vector2(0f, 0.20f);
            subtitle.rectTransform.anchorMax = new Vector2(1f, 0.48f);
            subtitle.rectTransform.offsetMin = subtitle.rectTransform.offsetMax = Vector2.zero;

            Text author = UiFactory.CreateText(titleArea, "Author", "© Nasser", 26, GameConstants.MutedPaper);
            author.rectTransform.anchorMin = new Vector2(0f, 0f);
            author.rectTransform.anchorMax = new Vector2(1f, 0.20f);
            author.rectTransform.offsetMin = author.rectTransform.offsetMax = Vector2.zero;

            continueButton = UiFactory.CreateButton(root, "Continue", Localization.T("continue"),
                () => OnContinue?.Invoke(), new Color(0.78f, 0.70f, 0.48f, 0.96f),
                new Vector2(560f, 92f), new Vector2(0f, 190f), new Vector2(0.5f, 0.5f));

            UiFactory.CreateButton(root, "NewJourney", Localization.T("new_journey"),
                () => OnNewJourney?.Invoke(), new Color(0.24f, 0.38f, 0.34f, 0.94f),
                new Vector2(560f, 86f), new Vector2(0f, 80f), new Vector2(0.5f, 0.5f));

            UiFactory.CreateButton(root, "Chapters", Localization.T("chapters"),
                () => OnChapters?.Invoke(), new Color(0.20f, 0.29f, 0.34f, 0.94f),
                new Vector2(560f, 86f), new Vector2(0f, -30f), new Vector2(0.5f, 0.5f));

            UiFactory.CreateButton(root, "Settings", Localization.T("settings"),
                () => OnSettings?.Invoke(), new Color(0.22f, 0.24f, 0.30f, 0.94f),
                new Vector2(560f, 86f), new Vector2(0f, -140f), new Vector2(0.5f, 0.5f));

            UiFactory.CreateButton(root, "Credits", Localization.T("credits") + "  (© Nasser)",
                () => OnCredits?.Invoke(), new Color(0.30f, 0.24f, 0.28f, 0.94f),
                new Vector2(560f, 86f), new Vector2(0f, -250f), new Vector2(0.5f, 0.5f));

            RectTransform footer = UiFactory.Centered(root, "Footer", new Vector2(1100f, 70f), new Vector2(0f, -440f));
            progress = UiFactory.CreateText(footer, "Progress", string.Empty, 26, GameConstants.MutedPaper);

            Text rights = UiFactory.CreateText(root.gameObject.transform, "RightsLine",
                GameConstants.CreditsLine1, 22, new Color(0.62f, 0.66f, 0.63f, 0.8f));
            rights.rectTransform.anchorMin = rights.rectTransform.anchorMax = new Vector2(0.5f, 0f);
            rights.rectTransform.sizeDelta = new Vector2(1100f, 50f);
            rights.rectTransform.anchoredPosition = new Vector2(0f, 18f);

            Refresh();
        }

        public void Refresh()
        {
            if (progress != null)
                progress.text = Localization.T("saved") + new CampaignManager().ProgressLabel();

            if (continueButton != null)
            {
                bool hasJourney = SaveManager.HasJourney();
                continueButton.interactable = true;
                Text label = continueButton.GetComponentInChildren<Text>();
                if (label != null)
                    label.text = Localization.T(hasJourney ? "continue" : "begin");
            }
        }
    }
}
