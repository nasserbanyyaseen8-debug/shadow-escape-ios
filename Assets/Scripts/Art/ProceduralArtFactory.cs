using System.Collections.Generic;
using UnityEngine;

namespace RootedEchoes.Art
{
    /// <summary>
    /// Builds every silhouette, emblem and panel texture from maths at runtime.
    /// Nothing here is imported from an existing game or asset pack.
    /// </summary>
    public static class ProceduralArtFactory
    {
        private static readonly Dictionary<string, Sprite> Cache = new Dictionary<string, Sprite>();

        public static Sprite Gradient(string key, Color top, Color bottom, int width = 32, int height = 256)
        {
            string id = "grad:" + key + ":" + width + "x" + height;
            if (Cache.TryGetValue(id, out Sprite cached)) return cached;

            var tex = NewTexture(width, height, id);
            var pixels = new Color32[width * height];
            for (int y = 0; y < height; y++)
            {
                float t = y / (float)(height - 1);
                Color baseColor = Color.Lerp(bottom, top, t);
                for (int x = 0; x < width; x++)
                {
                    float grain = Mathf.Sin((x * 12.9898f + y * 78.233f) * 0.015f) * 0.012f;
                    Color c = baseColor + new Color(grain, grain, grain, 0f);
                    pixels[y * width + x] = c;
                }
            }

            return Finish(tex, pixels, id);
        }

        public static Sprite RoundedRect(string key, Color color, int size = 96, float radius = 18f)
        {
            string id = "round:" + key + ":" + size + ":" + radius;
            if (Cache.TryGetValue(id, out Sprite cached)) return cached;

            var tex = NewTexture(size, size, id);
            var pixels = new Color32[size * size];
            float half = size * 0.5f;

            for (int y = 0; y < size; y++)
            {
                for (int x = 0; x < size; x++)
                {
                    float px = Mathf.Abs(x + 0.5f - half);
                    float py = Mathf.Abs(y + 0.5f - half);
                    float dx = Mathf.Max(0f, px - (half - radius));
                    float dy = Mathf.Max(0f, py - (half - radius));
                    float dist = Mathf.Sqrt(dx * dx + dy * dy);
                    float alpha = 1f - Mathf.Clamp01((dist - radius + 1f) / 2f);
                    pixels[y * size + x] = WithAlpha(color, color.a * alpha);
                }
            }

            // A real border lets uGUI render these panels as Sliced without
            // destroying the rounded corners when they are stretched wide.
            return Finish(tex, pixels, id, new Vector4(radius, radius, radius, radius));
        }

        public static Sprite Circle(string key, Color color, int size = 96, float ringWidth = 0f)
        {
            string id = "circle:" + key + ":" + size + ":" + ringWidth;
            if (Cache.TryGetValue(id, out Sprite cached)) return cached;

            var tex = NewTexture(size, size, id);
            var pixels = new Color32[size * size];
            float half = size * 0.5f;

            for (int y = 0; y < size; y++)
            {
                for (int x = 0; x < size; x++)
                {
                    float dx = (x + 0.5f - half) / half;
                    float dy = (y + 0.5f - half) / half;
                    float d = Mathf.Sqrt(dx * dx + dy * dy);
                    float alpha;

                    if (ringWidth <= 0f)
                        alpha = 1f - Mathf.Clamp01((d - 0.93f) / 0.07f);
                    else
                    {
                        float inner = Mathf.Max(0f, 1f - ringWidth);
                        alpha = Mathf.Clamp01((d - inner) / 0.06f) * (1f - Mathf.Clamp01((d - 0.93f) / 0.07f));
                    }

                    pixels[y * size + x] = WithAlpha(color, color.a * alpha);
                }
            }

            return Finish(tex, pixels, id);
        }

        public static Sprite Leaf(string key, Color color, int size = 128)
        {
            string id = "leaf:" + key + ":" + size;
            if (Cache.TryGetValue(id, out Sprite cached)) return cached;

            var tex = NewTexture(size, size, id);
            var pixels = new Color32[size * size];

            for (int y = 0; y < size; y++)
            {
                float ny = (y / (float)(size - 1)) * 2f - 1f;
                float width = Mathf.Pow(Mathf.Max(0f, 1f - ny * ny), 0.62f);
                for (int x = 0; x < size; x++)
                {
                    float nx = (x / (float)(size - 1)) * 2f - 1f;
                    float edge = Mathf.Abs(nx) - width;
                    float alpha = 1f - Mathf.Clamp01((edge + 0.035f) / 0.07f);
                    float vein = Mathf.Exp(-Mathf.Abs(nx) * 26f) * 0.16f;
                    Color c = color + new Color(vein, vein, vein, 0f);
                    pixels[y * size + x] = WithAlpha(c, c.a * alpha);
                }
            }

            return Finish(tex, pixels, id);
        }

        public static Sprite Diamond(string key, Color color, int size = 96, float ring = 0f)
        {
            string id = "diamond:" + key + ":" + size + ":" + ring;
            if (Cache.TryGetValue(id, out Sprite cached)) return cached;

            var tex = NewTexture(size, size, id);
            var pixels = new Color32[size * size];

            for (int y = 0; y < size; y++)
            {
                for (int x = 0; x < size; x++)
                {
                    float nx = Mathf.Abs((x / (float)(size - 1)) * 2f - 1f);
                    float ny = Mathf.Abs((y / (float)(size - 1)) * 2f - 1f);
                    float d = nx + ny;
                    float alpha = ring <= 0f
                        ? 1f - Mathf.Clamp01((d - 0.92f) / 0.08f)
                        : Mathf.Clamp01((d - (0.92f - ring)) / 0.07f) * (1f - Mathf.Clamp01((d - 0.92f) / 0.08f));
                    pixels[y * size + x] = WithAlpha(color, color.a * alpha);
                }
            }

            return Finish(tex, pixels, id);
        }

        public static Sprite Wave(string key, Color color, int width = 256, int height = 96)
        {
            string id = "wave:" + key + ":" + width + "x" + height;
            if (Cache.TryGetValue(id, out Sprite cached)) return cached;

            var tex = NewTexture(width, height, id);
            var pixels = new Color32[width * height];

            for (int y = 0; y < height; y++)
            {
                float ny = y / (float)(height - 1);
                for (int x = 0; x < width; x++)
                {
                    float nx = x / (float)(width - 1);
                    float center = 0.5f + Mathf.Sin(nx * Mathf.PI * 4f) * 0.16f;
                    float band = 1f - Mathf.Clamp01(Mathf.Abs(ny - center) / 0.22f);
                    float fade = Mathf.Sin(nx * Mathf.PI);
                    pixels[y * width + x] = WithAlpha(color, color.a * band * fade);
                }
            }

            return Finish(tex, pixels, id);
        }

        private static Texture2D NewTexture(int width, int height, string name)
        {
            var tex = new Texture2D(width, height, TextureFormat.RGBA32, false)
            {
                name = name,
                filterMode = FilterMode.Bilinear,
                wrapMode = TextureWrapMode.Clamp
            };
            return tex;
        }

        private static Sprite Finish(Texture2D tex, Color32[] pixels, string id, Vector4 border = default)
        {
            tex.SetPixels32(pixels);
            tex.Apply(false, false);
            Sprite sprite = Sprite.Create(tex, new Rect(0f, 0f, tex.width, tex.height),
                new Vector2(0.5f, 0.5f), 100f, 0u, SpriteMeshType.FullRect, border);
            sprite.name = id;
            Cache[id] = sprite;
            return sprite;
        }

        private static Color32 WithAlpha(Color color, float alpha)
        {
            color.a = Mathf.Clamp01(alpha);
            return color;
        }
    }
}
