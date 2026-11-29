using System.Collections.Generic;
using RootedEchoes.Art;
using RootedEchoes.Core;
using UnityEngine;

namespace RootedEchoes.World
{
    /// <summary>
    /// World-space layered parallax built from original leaf/circle silhouettes.
    /// Sprites use the URP 2D lit shader when available, so the global Light2D
    /// gently shapes them; a soft offset duplicate gives each layer a shadow.
    /// </summary>
    public sealed class ParallaxBackground : MonoBehaviour
    {
        private sealed class Layer
        {
            public Transform root;
            public SpriteRenderer main;
            public SpriteRenderer shadow;
            public float speed;
            public float span;
        }

        private readonly List<Layer> layers = new List<Layer>();
        private SpriteRenderer backdrop;
        private Material litMaterial;
        private int chapter = -1;

        public void Init()
        {
            Shader lit = Shader.Find("Universal Render Pipeline/2D/Sprite-Lit-Default");
            if (lit != null) litMaterial = new Material(lit);

            GameObject bg = new GameObject("Backdrop");
            bg.transform.SetParent(transform, false);
            bg.transform.localPosition = new Vector3(0f, 0f, 3f);
            backdrop = bg.AddComponent<SpriteRenderer>();
            backdrop.sortingOrder = -20;
            backdrop.transform.localScale = new Vector3(22f, 5.4f, 1f);

            CreateLayer(0, 0.09f, -1f, true);
            CreateLayer(1, 0.14f, 0f, false);
            CreateLayer(2, 0.21f, 1f, true);
            CreateLayer(3, 0.30f, 2f, false);

            SetPalette(0);
        }

        private void CreateLayer(int index, float speed, float z, bool useLeaf)
        {
            GameObject root = new GameObject("ParallaxLayer" + index);
            root.transform.SetParent(transform, false);
            root.transform.localPosition = new Vector3(index * 1.7f - 2.6f, -0.2f + index * 0.12f, z);

            GameObject shadowGo = new GameObject("SoftShadow");
            shadowGo.transform.SetParent(root.transform, false);
            shadowGo.transform.localPosition = new Vector3(0.10f, -0.09f, 0f);
            shadowGo.transform.localScale = new Vector3(1.02f, 1.02f, 1f);
            SpriteRenderer shadow = shadowGo.AddComponent<SpriteRenderer>();
            shadow.sortingOrder = index * 2 - 1;
            shadow.color = new Color(0f, 0f, 0f, 0.28f);
            if (litMaterial != null) shadow.material = litMaterial;

            SpriteRenderer main = root.gameObject.AddComponent<SpriteRenderer>();
            main.sortingOrder = index * 2;
            if (litMaterial != null) main.material = litMaterial;

            float scale = 3.2f + index * 0.9f;
            root.transform.localScale = new Vector3(scale, scale, 1f);

            layers.Add(new Layer
            {
                root = root.transform,
                main = main,
                shadow = shadow,
                speed = speed,
                span = 9.5f
            });

            shadow.sprite = useLeaf
                ? ProceduralArtFactory.Leaf("world-leaf", Color.white)
                : ProceduralArtFactory.Circle("world-circle", Color.white);
            main.sprite = shadow.sprite;
        }

        public void SetPalette(int newChapter)
        {
            if (newChapter == chapter) return;
            chapter = Mathf.Clamp(newChapter, 0, GameConstants.ChapterCount - 1);
            Color accent = GameConstants.ChapterPalettes[chapter];
            Color deep = Color.Lerp(GameConstants.DeepInk, accent, 0.35f);

            backdrop.sprite = ProceduralArtFactory.Gradient(
                "backdrop-" + chapter, deep, GameConstants.DeepInk);

            for (int i = 0; i < layers.Count; i++)
            {
                Layer layer = layers[i];
                Color tint = Color.Lerp(accent, GameConstants.DeepInk, i * 0.16f);
                tint.a = 0.80f - i * 0.08f;
                layer.main.color = tint;
                layer.shadow.color = new Color(0f, 0f, 0f, 0.24f - i * 0.03f);
            }
        }

        private void Update()
        {
            float dt = Time.unscaledDeltaTime;
            for (int i = 0; i < layers.Count; i++)
            {
                Layer layer = layers[i];
                Vector3 p = layer.root.localPosition;
                p.x += layer.speed * dt;
                if (p.x > layer.span) p.x = -layer.span;
                layer.root.localPosition = p;

                float breathe = 1f + Mathf.Sin(Time.unscaledTime * (0.18f + i * 0.04f) + i) * 0.025f;
                layer.root.localScale = new Vector3(
                    (3.2f + i * 0.9f) * breathe,
                    (3.2f + i * 0.9f) / breathe,
                    1f);
            }
        }
    }
}
