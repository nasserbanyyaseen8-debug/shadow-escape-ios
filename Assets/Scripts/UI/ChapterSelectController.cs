using System;
using RootedEchoes.Art;
using RootedEchoes.Core;
using UnityEngine;
using UnityEngine.UI;

namespace RootedEchoes.UI
{
    /// <summary>Chapter list with honest progress and lock state.</summary>
    public sealed class ChapterSelectController : MonoBehaviour
    {
        public Action<int> OnChapterSelected;
        public Action OnBack;

        private readonly Button[] buttons = new Button[GameConstants.ChapterCount];

        public void Setup(RectTransform root)
        {
            for (int i = root.childCount - 1; i >= 0; i--)
                Destroy(root.GetChild(i).gameObject);

            UiFactory.CreateImage(root, "ChaptersVeil", new Color(0.015f, 0.025f, 0.03f, 0.93f));

            Text title = UiFactory.CreateText(root, "Title", Localization.T("chapters_title"), 52, GameConstants.Gold,
                TextAnchor.MiddleCenter, FontStyle.Bold);
            title.rectTransform.anchorMin = new Vector2(0f, 0.88f);
            title.rectTransform.anchorMax = new Vector2(1f, 0.98f);
            title.rectTransform.offsetMin = title.rectTransform.offsetMax = Vector2.zero;

            // Five cards across the landscape frame; long titles wrap inside
            // each narrow card instead of overflowing the screen.
            for (int i = 0; i < GameConstants.ChapterCount; i++)
            {
                int chapter = i;
                float x = (i - 2) * 372f;
                buttons[i] = UiFactory.CreateButton(root, "Chapter" + (i + 1), string.Empty,
                    () => { if (SaveManager.IsChapterUnlocked(chapter)) OnChapterSelected?.Invoke(chapter); },
                    new Color(0.17f + i * 0.025f, 0.30f - i * 0.012f, 0.30f + i * 0.02f, 0.95f),
                    new Vector2(344f, 560f), new Vector2(x, -20f), new Vector2(0.5f, 0.5f), 26);

                // Original chapter artwork thumbnail, placed behind the label.
                Sprite art = ArtLibrary.Chapter(i);
                if (art != null)
                {
                    Image thumb = UiFactory.CreateImage(buttons[i].transform, "Artwork",
                        Color.white, art, false);
                    thumb.transform.SetSiblingIndex(1);
                    RectTransform rt = thumb.rectTransform;
                    rt.anchorMin = new Vector2(0.045f, 0.52f);
                    rt.anchorMax = new Vector2(0.955f, 0.97f);
                    rt.offsetMin = rt.offsetMax = Vector2.zero;
                }

                Text cardLabel = buttons[i].GetComponentInChildren<Text>();
                if (cardLabel != null)
                {
                    cardLabel.rectTransform.anchorMin = new Vector2(0.05f, 0.03f);
                    cardLabel.rectTransform.anchorMax = new Vector2(0.95f, 0.50f);
                    cardLabel.rectTransform.offsetMin = cardLabel.rectTransform.offsetMax = Vector2.zero;
                    cardLabel.color = GameConstants.Paper;
                }
            }

            UiFactory.CreateButton(root, "Back", Localization.T("back"), () => OnBack?.Invoke(),
                new Color(0.28f, 0.38f, 0.35f, 0.96f), new Vector2(380f, 80f),
                new Vector2(0f, -470f), new Vector2(0.5f, 0.5f), 32);

            Refresh();
        }

        public void Refresh()
        {
            for (int i = 0; i < buttons.Length; i++)
            {
                if (buttons[i] == null) continue;
                buttons[i].interactable = SaveManager.IsChapterUnlocked(i);
                int done = 0;
                for (int s = 0; s < GameConstants.StagesPerChapter; s++)
                    if (SaveManager.IsStageComplete(i, s)) done++;

                string state = !buttons[i].interactable
                    ? Localization.T("locked")
                    : done >= GameConstants.StagesPerChapter ? Localization.T("complete") : done + " / " + GameConstants.StagesPerChapter;

                Text label = buttons[i].GetComponentInChildren<Text>();
                if (label != null)
                    label.text = "0" + (i + 1) + "  " + Localization.Chapter(i) + "\n" + state;
            }
        }
    }
}
