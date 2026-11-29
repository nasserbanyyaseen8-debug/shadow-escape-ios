using UnityEngine;

namespace RootedEchoes.Core
{
    /// <summary>Shared, original branding and tuning values for the whole campaign.</summary>
    public static class GameConstants
    {
        public const string BundleId = "com.nasser.shadowescape";
        public const string Company = "Nasser";
        public const string Product = "Hidden Rooms by Nasser";
        public const string CreditsLine1 = "All rights reserved by Nasser";
        public const string CreditsLine2 = "Designed & developed by Nasser";
        public const string OriginalityNotice =
            "All puzzles, layouts, silhouettes, emblems, names and UI are original works by Nasser. " +
            "No assets or exact designs from existing games are copied or reused.";

        public const int ChapterCount = 5;
        public const int StagesPerChapter = 12;
        // Twelve hand-directed first-person rooms per chapter; each room needs
        // searching, item assembly and a lock, so the campaign lasts hours.
        public const int TargetMinutesPerChapter = 90;

        public static readonly string[] ChapterTitles =
        {
            "Awakening & Rooted Echoes",
            "Shifting Tides & Harmonic Stones",
            "Mirror of Twilight & Astral Glyphs",
            "Fractured Canopy & Temporal Loom",
            "The Final Sanctuary & Grand Synthesis"
        };

        // One distinct palette per chapter. Used by UI, parallax, particles and puzzle nodes.
        public static readonly Color[] ChapterPalettes =
        {
            new Color(0.16f, 0.34f, 0.29f, 1f),
            new Color(0.13f, 0.26f, 0.42f, 1f),
            new Color(0.34f, 0.19f, 0.42f, 1f),
            new Color(0.42f, 0.24f, 0.15f, 1f),
            new Color(0.14f, 0.38f, 0.36f, 1f)
        };

        public static readonly Color DeepInk = new Color(0.035f, 0.048f, 0.058f, 1f);
        public static readonly Color Paper = new Color(0.88f, 0.91f, 0.87f, 1f);
        public static readonly Color MutedPaper = new Color(0.66f, 0.72f, 0.69f, 1f);
        public static readonly Color Gold = new Color(0.86f, 0.72f, 0.42f, 1f);
    }
}
