using System;
using RootedEchoes.Core;
using UnityEngine;
using UnityEngine.UI;

namespace RootedEchoes.UI
{
    /// <summary>Audio, hint and language settings backed by SaveManager.</summary>
    public sealed class SettingsController : MonoBehaviour
    {
        public Action OnBack;
        public Action OnLanguageChanged;

        private Slider music;
        private Slider sfx;
        private Slider ambience;
        private Toggle hints;

        public void Setup(RectTransform root)
        {
            for (int i = root.childCount - 1; i >= 0; i--)
                Destroy(root.GetChild(i).gameObject);

            UiFactory.CreateImage(root, "SettingsVeil", new Color(0.015f, 0.025f, 0.03f, 0.93f));

            Image card = UiFactory.CreatePanel(root, "SettingsCard", new Color(0.08f, 0.12f, 0.14f, 0.97f));
            card.rectTransform.anchorMin = card.rectTransform.anchorMax = new Vector2(0.5f, 0.5f);
            card.rectTransform.sizeDelta = new Vector2(1180f, 820f);
            card.rectTransform.anchoredPosition = Vector2.zero;

            Text title = UiFactory.CreateText(card.transform, "Title", Localization.T("settings"), 58,
                GameConstants.Gold, TextAnchor.MiddleCenter, FontStyle.Bold);
            title.rectTransform.anchorMin = new Vector2(0f, 0.86f);
            title.rectTransform.anchorMax = new Vector2(1f, 0.98f);
            title.rectTransform.offsetMin = title.rectTransform.offsetMax = Vector2.zero;

            SettingsData data = SaveManager.Profile.settings;
            AddLabel(card.transform, "MusicLabel", Localization.T("music"), 0.72f);
            music = UiFactory.CreateSlider(card.transform, "Music", data.music, v =>
            {
                SaveManager.Profile.settings.music = v;
                SaveManager.Save();
                AudioController.Instance?.ApplySettings(SaveManager.Profile.settings);
            }, GameConstants.Gold);
            Place(music, 0.65f);

            AddLabel(card.transform, "SfxLabel", Localization.T("sfx"), 0.55f);
            sfx = UiFactory.CreateSlider(card.transform, "Sfx", data.sfx, v =>
            {
                SaveManager.Profile.settings.sfx = v;
                SaveManager.Save();
                AudioController.Instance?.ApplySettings(SaveManager.Profile.settings);
            }, new Color(0.55f, 0.74f, 0.68f, 1f));
            Place(sfx, 0.48f);

            AddLabel(card.transform, "AmbienceLabel", Localization.T("ambience"), 0.38f);
            ambience = UiFactory.CreateSlider(card.transform, "Ambience", data.ambience, v =>
            {
                SaveManager.Profile.settings.ambience = v;
                SaveManager.Save();
                AudioController.Instance?.ApplySettings(SaveManager.Profile.settings);
            }, new Color(0.52f, 0.62f, 0.82f, 1f));
            Place(ambience, 0.31f);

            hints = UiFactory.CreateToggle(card.transform, Localization.T("hint_mode"), data.hintMode, v =>
            {
                SaveManager.Profile.settings.hintMode = v;
                SaveManager.Save();
            }, GameConstants.Gold);
            Place(hints, 0.21f);

            string currentLanguage = Localization.IsArabic
                ? Localization.T("language_ar")
                : Localization.T("language_en");
            UiFactory.CreateButton(card.transform, "Language",
                Localization.T("language") + ": " + currentLanguage,
                () =>
                {
                    Localization.SetLanguage(Localization.IsArabic ? 1 : 0);
                    OnLanguageChanged?.Invoke();
                },
                new Color(0.32f, 0.28f, 0.42f, 0.96f), new Vector2(620f, 74f),
                new Vector2(0f, 0.12f), new Vector2(0.5f, 0.12f), 30);

            UiFactory.CreateButton(card.transform, "Back", Localization.T("back"), () => OnBack?.Invoke(),
                new Color(0.28f, 0.38f, 0.35f, 0.96f), new Vector2(520f, 80f),
                new Vector2(0f, 0.04f), new Vector2(0.5f, 0.04f), 32);
        }

        private static void AddLabel(Transform parent, string name, string value, float anchorY)
        {
            Text label = UiFactory.CreateText(parent, name, value, 32, GameConstants.Paper, TextAnchor.MiddleLeft);
            label.rectTransform.anchorMin = label.rectTransform.anchorMax = new Vector2(0.08f, anchorY);
            label.rectTransform.pivot = new Vector2(0f, 0.5f);
            label.rectTransform.sizeDelta = new Vector2(400f, 52f);
            label.rectTransform.anchoredPosition = new Vector2(40f, 42f);
        }

        private static void Place(Component component, float anchorY)
        {
            RectTransform rt = component.GetComponent<RectTransform>();
            rt.anchorMin = rt.anchorMax = new Vector2(0.5f, anchorY);
            rt.pivot = new Vector2(0.5f, 0.5f);
            rt.anchoredPosition = new Vector2(0f, 0f);
        }
    }
}
