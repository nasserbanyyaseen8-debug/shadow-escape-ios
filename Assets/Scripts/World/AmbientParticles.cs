using System.Collections.Generic;
using RootedEchoes.Art;
using RootedEchoes.Core;
using UnityEngine;
using UnityEngine.UI;

namespace RootedEchoes.World
{
    /// <summary>Gentle drifting motes, drawn from an original soft-circle sprite.</summary>
    public sealed class AmbientParticles : MonoBehaviour
    {
        private sealed class Mote
        {
            public RectTransform rect;
            public Image image;
            public float speed;
            public float sway;
            public float phase;
            public float baseAlpha;
        }

        private readonly List<Mote> motes = new List<Mote>();
        private RectTransform parent;
        private Color tint;

        public void Init(RectTransform layer, int chapter)
        {
            parent = layer;
            SetPalette(chapter);

            var random = new System.Random(9137);
            for (int i = 0; i < 22; i++)
            {
                GameObject go = new GameObject("Mote" + i, typeof(RectTransform), typeof(CanvasRenderer), typeof(Image));
                RectTransform rt = go.GetComponent<RectTransform>();
                rt.SetParent(parent, false);
                rt.anchorMin = rt.anchorMax = new Vector2(0.5f, 0.5f);
                rt.pivot = new Vector2(0.5f, 0.5f);
                rt.sizeDelta = Vector2.one * (10f + random.Next(0, 24));
                rt.anchoredPosition = new Vector2((float)(random.NextDouble() * 1000d - 500d),
                                                  (float)(random.NextDouble() * 1800d - 900d));

                Image image = go.GetComponent<Image>();
                image.sprite = ProceduralArtFactory.Circle("mote", Color.white);
                image.raycastTarget = false;

                motes.Add(new Mote
                {
                    rect = rt,
                    image = image,
                    speed = 8f + (float)random.NextDouble() * 18f,
                    sway = 12f + (float)random.NextDouble() * 26f,
                    phase = (float)random.NextDouble() * 10f,
                    baseAlpha = 0.12f + (float)random.NextDouble() * 0.28f
                });
            }
        }

        public void SetPalette(int chapter)
        {
            tint = Color.Lerp(GameConstants.ChapterPalettes[Mathf.Clamp(chapter, 0, GameConstants.ChapterCount - 1)],
                              GameConstants.Paper, 0.55f);
            for (int i = 0; i < motes.Count; i++)
            {
                Color c = tint;
                c.a = motes[i].baseAlpha;
                motes[i].image.color = c;
            }
        }

        private void Update()
        {
            if (parent == null) return;
            float t = Time.unscaledTime;
            float height = parent.rect.height * 0.5f + 40f;

            for (int i = 0; i < motes.Count; i++)
            {
                Mote m = motes[i];
                Vector2 p = m.rect.anchoredPosition;
                p.y += m.speed * Time.unscaledDeltaTime;
                if (p.y > height) p.y = -height;

                p.x = Mathf.Sin(t * 0.32f + m.phase) * m.sway + (i % 2 == 0 ? -180f : 180f);
                m.rect.anchoredPosition = p;

                Color c = tint;
                c.a = m.baseAlpha * (0.65f + 0.35f * Mathf.Sin(t * 0.8f + m.phase));
                m.image.color = c;
            }
        }
    }
}
