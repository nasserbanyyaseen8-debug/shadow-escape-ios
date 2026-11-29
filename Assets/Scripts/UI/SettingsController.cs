using System;
using RootedEchoes.Core;
using UnityEngine;
using UnityEngine.UI;

namespace RootedEchoes.UI
{
    /// <summary>Audio and hint settings backed by SaveManager.</summary>
    public sealed class SettingsController : MonoBehaviour
    {
        public Action OnBack;

        private Slider music;
        private Slider sfx;
        private Slider ambience;
        private Toggle hints;

        public void Setup(RectTransform root)
        {
            UiFactory.CreateImage(root, "SettingsVeil", new Color(0.015f, 0.025f, 0.03f, 0.93f));

            Image card = UiFactory.CreatePanel(root, "SettingsCard", new Color(0.08f, 0.12f, 0.14f, 0.97f));
            card.rectTransform.anchorMin = card.rectTransform.anchorMax = new Vector2(0.5f, 0.5f);
            card.rectTransform.sizeDelta = new Vector2(1180f, 820f);
            card.rectTransform.anchoredPosition = Vector2.zero;

            Text title = UiFactory.CreateText(card.transform, "Title", "SETTINGS", 58, GameConstants.Gold,
                TextAnchor.MiddleCenter, FontStyle.Bold);
            title.rectTransform.anchorMin = new Vector2(0f, 0.86f);
            title.rectTransform.anchorMax = new Vector2(1f, 0.98f);
            title.rectTransform.offsetMin = title.rectTransform.offsetMax = Vector2.zero;

            SettingsData data = SaveManager.Profile.settings;
            AddLabel(card.transform, "MusicLabel", "Music", 0.72f);
            music = UiFactory.CreateSlider(card.transform, "Music", data.music, v =>
            {
                SaveManager.Profile.settings.music = v;
                SaveManager.Save();
                AudioController.Instance?.ApplySettings(SaveManager.Profile.settings);
            }, GameConstants.Gold);
            Place(music, 0.65f);

            AddLabel(card.transform, "SfxLabel", "SFX", 0.55f);
            sfx = UiFactory.CreateSlider(card.transform, "Sfx", data.sfx, v =>
            {
                SaveManager.Profile.settings.sfx = v;
                SaveManager.Save();
                AudioController.Instance?.ApplySettings(SaveManager.Profile.settings);
            }, new Color(0.55f, 0.74f, 0.68f, 1f));
            Place(sfx, 0.48f);

            AddLabel(card.transform, "AmbienceLabel", "Ambience", 0.38f);
            ambience = UiFactory.CreateSlider(card.transform, "Ambience", data.ambience, v =>
            {
                SaveManager.Profile.settings.ambience = v;
                SaveManager.Save();
                AudioController.Instance?.ApplySettings(SaveManager.Profile.settings);
            }, new Color(0.52f, 0.62f, 0.82f, 1f));
            Place(ambience, 0.31f);

            hints = UiFactory.CreateToggle(card.transform, "Hint Mode", data.hintMode, v =>
            {
                SaveManager.Profile.settings.hintMode = v;
                SaveManager.Save();
            }, GameConstants.Gold);
            Place(hints, 0.16f);

            UiFactory.CreateButton(card.transform, "Back", "Back", () => OnBack?.Invoke(),
                new Color(0.28f, 0.38f, 0.35f, 0.96f), new Vector2(520f, 96f),
                new Vector2(0f, 0.08f), new Vector2(0.5f, 0.08f), 36);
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
