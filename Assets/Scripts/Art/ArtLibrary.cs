using RootedEchoes.Core;
using UnityEngine;

namespace RootedEchoes.Art
{
    /// <summary>
    /// Loads the original PNG artwork generated for this game. Every image is
    /// authored procedurally for Rooted Echoes; there are no imported assets
    /// from other games or asset packs.
    /// </summary>
    public static class ArtLibrary
    {
        public const string TitleSplash = "Art/TitleSplash";

        public static Sprite Chapter(int index)
        {
            return Resources.Load<Sprite>("Art/Chapter" +
                (Mathf.Clamp(index, 0, GameConstants.ChapterCount - 1) + 1));
        }

        public static Sprite Title()
        {
            return Resources.Load<Sprite>(TitleSplash);
        }
    }
}
