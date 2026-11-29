using UnityEngine;

namespace RootedEchoes.Core
{
    /// <summary>
    /// Owns campaign navigation and progression rules. The UI never decides unlock
    /// logic by itself: it asks CampaignManager, which in turn uses SaveManager.
    /// </summary>
    public sealed class CampaignManager
    {
        public int ChapterIndex { get; private set; }
        public int StageIndex { get; private set; }

        public void LoadLastPosition()
        {
            SaveManager.Load();
            ChapterIndex = SaveManager.Profile.lastChapter;
            StageIndex = SaveManager.Profile.lastStage;

            if (!SaveManager.IsChapterUnlocked(ChapterIndex))
            {
                ChapterIndex = 0;
                StageIndex = 0;
            }
        }

        public void StartChapter(int chapter)
        {
            if (!SaveManager.IsChapterUnlocked(chapter)) return;
            ChapterIndex = Mathf.Clamp(chapter, 0, GameConstants.ChapterCount - 1);
            StageIndex = 0;
            SaveManager.SetLastPosition(ChapterIndex, StageIndex);
        }

        public void StartStage(int chapter, int stage)
        {
            if (!SaveManager.IsChapterUnlocked(chapter)) return;
            ChapterIndex = Mathf.Clamp(chapter, 0, GameConstants.ChapterCount - 1);
            StageIndex = Mathf.Clamp(stage, 0, GameConstants.StagesPerChapter - 1);
            SaveManager.SetLastPosition(ChapterIndex, StageIndex);
        }

        /// <summary>Records a solved stage and moves the cursor to the next one.</summary>
        /// <returns>True when the whole chapter was completed by this solve.</returns>
        public bool CompleteCurrentStage()
        {
            SaveManager.MarkStageComplete(ChapterIndex, StageIndex);

            bool chapterFinished = StageIndex >= GameConstants.StagesPerChapter - 1;
            if (chapterFinished)
            {
                if (ChapterIndex < GameConstants.ChapterCount - 1)
                    SaveManager.SetLastPosition(ChapterIndex + 1, 0);
                else if (SaveManager.Profile != null && SaveManager.Profile.completedAll)
                    SaveManager.SetLastPosition(0, 0);
                else
                    SaveManager.SetLastPosition(ChapterIndex, StageIndex);
            }
            else
            {
                StageIndex++;
                SaveManager.SetLastPosition(ChapterIndex, StageIndex);
            }

            return chapterFinished;
        }

        public void AdvanceToNextChapter()
        {
            if (ChapterIndex < GameConstants.ChapterCount - 1)
                StartChapter(ChapterIndex + 1);
        }

        public bool IsFinalChapter => ChapterIndex == GameConstants.ChapterCount - 1;

        public string ProgressLabel()
        {
            int completed = SaveManager.CompletedStageCount();
            int total = GameConstants.ChapterCount * GameConstants.StagesPerChapter;
            return completed + Localization.F("rooms", total);
        }
    }
}
