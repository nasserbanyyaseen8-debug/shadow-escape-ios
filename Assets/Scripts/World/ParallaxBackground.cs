using System.Collections.Generic;
using RootedEchoes.Art;
using RootedEchoes.Core;
using UnityEngine;

namespace RootedEchoes.World
{
    /// <summary>
    /// World-space layered parallax. The full-bleed artwork is one of the six
    /// original PNG backdrops; procedural leaf/circle silhouettes drift above it
    /// with soft offset shadows. URP 2D lighting shapes the layers gently.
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
        private int chapter;
        private string currentArt;

        public void Init()
        {
            Shader lit = Shader.Find("Universal Render Pipeline/2D/Sprite-Lit-Default");
            if (lit != null) litMaterial = new Material(lit);

            GameObject bg = new GameObject("Backdrop");
            bg.transform.SetParent(transform, false);
            bg.transform.localPosition = new Vector3(0f, 0f, 3f);
            backdrop = bg.AddComponent<SpriteRenderer>();
            backdrop.sortingOrder = -20;

            CreateLayer(0, 0.09f, -1f, true);
            CreateLayer(1, 0.14f, 0f, false);
            CreateLayer(2, 0.21f, 1f, true);
            CreateLayer(3, 0.30f, 2f, false);

            chapter = 0;
            ApplyLayerTints(0);
            SetArtwork(ArtLibrary.TitleSplash);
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

        /// <summary>Switch the full-bleed image (title or one of the five chapters).</summary>
        public void SetArtwork(string resourcePath)
        {
            if (string.IsNullOrEmpty(resourcePath) || resourcePath == currentArt) return;
            currentArt = resourcePath;

            Sprite art = Resources.Load<Sprite>(resourcePath);
            if (art != null)
            {
                backdrop.sprite = art;
                backdrop.color = Color.white;
            }
            else
            {
                Color accent = GameConstants.ChapterPalettes[Mathf.Clamp(chapter, 0, GameConstants.ChapterCount - 1)];
                backdrop.sprite = ProceduralArtFactory.Gradient(
                    "backdrop-" + chapter, Color.Lerp(GameConstants.DeepInk, accent, 0.35f), GameConstants.DeepInk);
                backdrop.color = Color.white;
            }

            FitBackdrop();
        }

        /// <summary>Title and main menu share the splash artwork.</summary>
        public void SetMenuArtwork()
        {
            ApplyLayerTints(chapter);
            SetArtwork(ArtLibrary.TitleSplash);
        }

        public void SetPalette(int newChapter)
        {
            chapter = Mathf.Clamp(newChapter, 0, GameConstants.ChapterCount - 1);
            ApplyLayerTints(chapter);
            SetArtwork("Art/Chapter" + (chapter + 1));
        }

        private void ApplyLayerTints(int index)
        {
            Color accent = GameConstants.ChapterPalettes[Mathf.Clamp(index, 0, GameConstants.ChapterCount - 1)];
            for (int i = 0; i < layers.Count; i++)
            {
                Layer layer = layers[i];
                Color tint = Color.Lerp(accent, GameConstants.DeepInk, i * 0.16f);
                tint.a = 0.80f - i * 0.08f;
                layer.main.color = tint;
                layer.shadow.color = new Color(0f, 0f, 0f, 0.24f - i * 0.03f);
            }
        }

        private void FitBackdrop()
        {
            if (backdrop == null || backdrop.sprite == null) return;
            Vector2 size = backdrop.sprite.bounds.size;
            Camera cam = Camera.main;
            float height = cam != null ? cam.orthographicSize * 2f : 10f;
            float width = height * (cam != null ? cam.aspect : 16f / 9f);
            float scale = Mathf.Max(width / Mathf.Max(size.x, 0.01f),
                height / Mathf.Max(size.y, 0.01f)) * 1.02f;
            backdrop.transform.localScale = new Vector3(scale, scale, 1f);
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
