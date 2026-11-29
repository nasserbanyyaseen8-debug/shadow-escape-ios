using System;
using UnityEngine;

namespace RootedEchoes.Core
{
    [Serializable]
    public sealed class SettingsData
    {
        public float music = 0.55f;
        public float sfx = 0.80f;
        public float ambience = 0.45f;
        public bool hintMode = true;
        public bool muted;
        // 0 = Arabic (default), 1 = English.
        public int language;
    }

    /// <summary>
    /// Flat, version-tolerant save profile. JSON-friendly arrays are indexed by
    /// chapter * StagesPerChapter + stage, which avoids dictionaries (JsonUtility
    /// cannot serialise them) and keeps PlayerPrefs writes tiny.
    /// </summary>
    [Serializable]
    public sealed class PlayerProfile
    {
        public int lastChapter;
        public int lastStage;
        public bool completedAll;
        public int totalMoves;
        public int hintsUsed;

        public bool[] chapterCompleted = new bool[GameConstants.ChapterCount];
        public bool[] stageCompleted = new bool[GameConstants.ChapterCount * GameConstants.StagesPerChapter];
        public string[] stageStates = new string[GameConstants.ChapterCount * GameConstants.StagesPerChapter];
        public int[] hintLevelsUsed = new int[GameConstants.ChapterCount * GameConstants.StagesPerChapter];
        public SettingsData settings = new SettingsData();

        public void EnsureArrays()
        {
            int total = GameConstants.ChapterCount * GameConstants.StagesPerChapter;

            if (chapterCompleted == null || chapterCompleted.Length != GameConstants.ChapterCount)
                chapterCompleted = new bool[GameConstants.ChapterCount];

            if (stageCompleted == null || stageCompleted.Length != total)
                stageCompleted = new bool[total];

            if (stageStates == null || stageStates.Length != total)
                stageStates = new string[total];

            if (hintLevelsUsed == null || hintLevelsUsed.Length != total)
                hintLevelsUsed = new int[total];

            if (settings == null) settings = new SettingsData();

            for (int i = 0; i < total; i++)
                if (stageStates[i] == null) stageStates[i] = string.Empty;
        }
    }

    /// <summary>Automatic persistence for chapter, sub-stage, settings and hints.</summary>
    public static class SaveManager
    {
        private const string Key = "HiddenRooms.Profile.v6";

        public static PlayerProfile Profile { get; private set; }

        public static void Load()
        {
            string json = PlayerPrefs.GetString(Key, string.Empty);
            Profile = NewProfile();
            if (!string.IsNullOrEmpty(json))
            {
                try
                {
                    var loaded = JsonUtility.FromJson<PlayerProfile>(json);
                    if (loaded != null) Profile = loaded;
                }
                catch (Exception)
                {
                    Profile = NewProfile();
                }
            }

            if (Profile == null) Profile = NewProfile();
            Profile.EnsureArrays();

            Profile.lastChapter = Mathf.Clamp(Profile.lastChapter, 0, GameConstants.ChapterCount - 1);
            Profile.lastStage = Mathf.Clamp(Profile.lastStage, 0, GameConstants.StagesPerChapter - 1);
        }

        private static PlayerProfile NewProfile()
        {
            var profile = new PlayerProfile();
            profile.EnsureArrays();
            return profile;
        }

        public static void Save()
        {
            if (Profile == null) Load();
            Profile.EnsureArrays();
            PlayerPrefs.SetString(Key, JsonUtility.ToJson(Profile));
            PlayerPrefs.Save();
        }

        public static void ResetAll()
        {
            Profile = NewProfile();
            Save();
        }

        public static int Index(int chapter, int stage)
        {
            return Mathf.Clamp(chapter, 0, GameConstants.ChapterCount - 1) * GameConstants.StagesPerChapter +
                   Mathf.Clamp(stage, 0, GameConstants.StagesPerChapter - 1);
        }

        public static void SetLastPosition(int chapter, int stage)
        {
            Profile.lastChapter = Mathf.Clamp(chapter, 0, GameConstants.ChapterCount - 1);
            Profile.lastStage = Mathf.Clamp(stage, 0, GameConstants.StagesPerChapter - 1);
            Save();
        }

        public static string GetStageState(int chapter, int stage)
        {
            Profile.EnsureArrays();
            return Profile.stageStates[Index(chapter, stage)] ?? string.Empty;
        }

        public static void SetStageState(int chapter, int stage, string state)
        {
            Profile.EnsureArrays();
            Profile.stageStates[Index(chapter, stage)] = state ?? string.Empty;
            Profile.totalMoves++;
            Save();
        }

        public static bool IsStageComplete(int chapter, int stage)
        {
            Profile.EnsureArrays();
            return Profile.stageCompleted[Index(chapter, stage)];
        }

        public static void MarkStageComplete(int chapter, int stage)
        {
            Profile.EnsureArrays();
            Profile.stageCompleted[Index(chapter, stage)] = true;

            if (stage == GameConstants.StagesPerChapter - 1)
                Profile.chapterCompleted[chapter] = true;

            bool all = true;
            for (int c = 0; c < GameConstants.ChapterCount; c++)
                all &= Profile.chapterCompleted[c];

            Profile.completedAll = all;
            Save();
        }

        public static bool IsChapterUnlocked(int chapter)
        {
            if (chapter <= 0) return true;
            if (chapter >= GameConstants.ChapterCount) return false;
            Profile.EnsureArrays();
            return Profile.chapterCompleted[chapter - 1];
        }

        public static int CompletedStageCount()
        {
            Profile.EnsureArrays();
            int count = 0;
            for (int i = 0; i < Profile.stageCompleted.Length; i++)
                if (Profile.stageCompleted[i]) count++;
            return count;
        }

        public static int NextHintLevel(int chapter, int stage)
        {
            Profile.EnsureArrays();
            int index = Index(chapter, stage);
            int level = Profile.hintLevelsUsed[index];
            Profile.hintLevelsUsed[index] = Mathf.Min(2, level + 1);
            Profile.hintsUsed++;
            Save();
            return level;
        }

        public static void ResetHintLevels(int chapter, int stage)
        {
            Profile.EnsureArrays();
            Profile.hintLevelsUsed[Index(chapter, stage)] = 0;
            Save();
        }

        public static bool HasJourney()
        {
            Profile.EnsureArrays();
            if (Profile.completedAll) return true;
            if (Profile.totalMoves > 0) return true;
            return Profile.chapterCompleted[0] || !string.IsNullOrEmpty(Profile.stageStates[0]);
        }
    }
}
