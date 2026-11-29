using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.UI;

namespace DreamEscape
{
    public class Joystick : MonoBehaviour, IPointerDownHandler, IDragHandler, IPointerUpHandler
    {
        public Vector2 Value { get; private set; }

        private RectTransform area;
        private RectTransform knob;
        private float radius = 52f;

        public void Setup(RectTransform areaRect)
        {
            area = areaRect;

            Image baseImg = area.gameObject.AddComponent<Image>();
            baseImg.color = new Color(0, 0, 0, 0.30f);
            Outline outline = area.gameObject.AddComponent<Outline>();
            outline.effectColor = Theme.Line;
            outline.effectDistance = new Vector2(2, -2);

            RectTransform knobRect = Ui.Rect("Knob", area, Vector2.zero, new Vector2(52, 52));
            Image knobImg = knobRect.gameObject.AddComponent<Image>();
            knobImg.color = new Color(Theme.Mint.r, Theme.Mint.g, Theme.Mint.b, 0.78f);
            Outline knobOutline = knobRect.gameObject.AddComponent<Outline>();
            knobOutline.effectColor = Theme.Cream;
            knobOutline.effectDistance = new Vector2(1, -1);
            knob = knobRect;
        }

        public void OnPointerDown(PointerEventData eventData) { Apply(eventData); }

        public void OnDrag(PointerEventData eventData) { Apply(eventData); }

        public void OnPointerUp(PointerEventData eventData)
        {
            Value = Vector2.zero;
            if (knob != null) knob.anchoredPosition = Vector2.zero;
        }

        private void Apply(PointerEventData eventData)
        {
            if (area == null || knob == null) return;
            Vector2 local;
            if (!RectTransformUtility.ScreenPointToLocalPointInRectangle(area, eventData.position, eventData.pressEventCamera, out local))
                return;
            if (local.magnitude > radius) local = local.normalized * radius;
            knob.anchoredPosition = local;
            Value = local / radius;
        }
    }
}
