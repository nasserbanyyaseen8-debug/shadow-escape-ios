using System;
using RootedEchoes.Core;
using UnityEngine;
using UnityEngine.UI;

namespace RootedEchoes.UI
{
    /// <summary>Dedicated in-game Credits screen featuring Nasser and the originality notice.</summary>
    public sealed class CreditsController : MonoBehaviour
    {
        public Action OnBack;

        public void Setup(RectTransform root)
        {
            for (int i = root.childCount - 1; i >= 0; i--)
                Destroy(root.GetChild(i).gameObject);

            UiFactory.CreateImage(root, "CreditsVeil", new Color(0.015f, 0.025f, 0.03f, 0.93f));

            Image card = UiFactory.CreatePanel(root, "CreditsCard", new Color(0.09f, 0.13f, 0.14f, 0.96f));
            card.rectTransform.anchorMin = new Vector2(0.5f, 0.5f);
            card.rectTransform.anchorMax = new Vector2(0.5f, 0.5f);
            card.rectTransform.sizeDelta = new Vector2(1320f, 860f);
            card.rectTransform.anchoredPosition = Vector2.zero;

            Text title = UiFactory.CreateText(card.transform, "Title", Localization.T("credits"), 62, GameConstants.Gold,
                TextAnchor.MiddleCenter, FontStyle.Bold);
            title.rectTransform.anchorMin = new Vector2(0f, 0.83f);
            title.rectTransform.anchorMax = new Vector2(1f, 0.96f);
            title.rectTransform.offsetMin = title.rectTransform.offsetMax = Vector2.zero;

            Text roles = UiFactory.CreateText(card.transform, "Roles",
                Localization.T("developer"), 38, GameConstants.Paper);
            roles.rectTransform.anchorMin = new Vector2(0.08f, 0.58f);
            roles.rectTransform.anchorMax = new Vector2(0.92f, 0.82f);
            roles.rectTransform.offsetMin = roles.rectTransform.offsetMax = Vector2.zero;

            Text exact = UiFactory.CreateText(card.transform, "ExactCredits",
                GameConstants.CreditsLine1 + "\n" + GameConstants.CreditsLine2, 34, GameConstants.Gold);
            exact.rectTransform.anchorMin = new Vector2(0.08f, 0.40f);
            exact.rectTransform.anchorMax = new Vector2(0.92f, 0.58f);
            exact.rectTransform.offsetMin = exact.rectTransform.offsetMax = Vector2.zero;

            Text notice = UiFactory.CreateText(card.transform, "Originality",
                (Localization.IsArabic ? "إشعار الأصالة\n" : "ORIGINALITY NOTICE\n") + Localization.T("originality_notice"),
                28, GameConstants.MutedPaper);
            notice.rectTransform.anchorMin = new Vector2(0.08f, 0.14f);
            notice.rectTransform.anchorMax = new Vector2(0.92f, 0.39f);
            notice.rectTransform.offsetMin = notice.rectTransform.offsetMax = Vector2.zero;

            UiFactory.CreateButton(card.transform, "Back", Localization.T("back"), () => OnBack?.Invoke(),
                new Color(0.28f, 0.38f, 0.35f, 0.96f), new Vector2(520f, 96f),
                new Vector2(0f, 0f), new Vector2(0.5f, 0.08f), 36);
        }
    }
}
