using System.Collections;
using RootedEchoes.Art;
using RootedEchoes.Puzzles;
using RootedEchoes.UI;
using RootedEchoes.World;
using UnityEngine;
using UnityEngine.UI;

namespace RootedEchoes.Core
{
    /// <summary>
    /// Single-scene native app coordinator. It creates the full-bleed artwork,
    /// safe-area UI, all controllers and the chapter modules at runtime, then
    /// routes menu / puzzle / overlay transitions.
    /// </summary>
    public sealed class GameApp : MonoBehaviour
    {
        public static GameApp Instance { get; private set; }

        private enum NextAction { None, NextStage, NextChapter, MainMenu }

        private CampaignManager campaign;
        private Canvas canvas;
        private RectTransform fullBleed;
        private RectTransform safeRoot;
        private Image artworkBackground;
        private ScreenFader fader;
        private ParallaxBackground parallax;
        private AmbientParticles particles;

        private RectTransform titleScreen;
        private RectTransform mainScreen;
        private RectTransform chapterScreen;
        private RectTransform settingsScreen;
        private RectTransform creditsScreen;
        private RectTransform puzzleScreen;
        private RectTransform overlayScreen;

        private MainMenuController mainMenu;
        private ChapterSelectController chapterSelect;
        private SettingsController settings;
        private CreditsController credits;
        private HUDController hud;
        private PuzzleController puzzle;
        private OverlayController overlay;
        private PuzzleChapterController[] chapters;

        private NextAction nextAction;
        private Image loadingFill;
        private Text loadingText;
        private bool titleExitStarted;

        // The splash stays visible briefly, but the main menu is guaranteed
        // within 15 seconds even if a warm-up step misbehaves.
        private const float MinSplashSeconds = 3.4f;
        private const float MaxSplashSeconds = 14f;

        private void Awake()
        {
            if (Instance != null && Instance != this)
            {
                Destroy(gameObject);
                return;
            }

            Instance = this;
            Application.targetFrameRate = 60;
            SaveManager.Load();
            campaign = new CampaignManager();
            campaign.LoadLastPosition();

            AudioController.Create(gameObject).ApplySettings(SaveManager.Profile.settings);
            CreateChapterModules();
            BuildCanvas();
            BuildWorld();
            BuildScreens();
            WireEvents();
            ShowTitleScreen();
        }

        private void CreateChapterModules()
        {
            chapters = new PuzzleChapterController[]
            {
                gameObject.AddComponent<Chapter1Controller>(),
                gameObject.AddComponent<Chapter2Controller>(),
                gameObject.AddComponent<Chapter3Controller>(),
                gameObject.AddComponent<Chapter4Controller>(),
                gameObject.AddComponent<Chapter5Controller>()
            };
        }

        private void BuildCanvas()
        {
            canvas = UiFactory.CreateCanvas("NativeCanvas");

            fullBleed = UiFactory.Stretch(canvas.transform, "FullBleedArtwork");
            // The real artwork lives in the world behind the overlay canvas.
            // This translucent veil only unifies the image with the UI palette.
            artworkBackground = UiFactory.CreateImage(fullBleed, "AtmosphereVeil",
                new Color(1f, 1f, 1f, 0.14f));
            artworkBackground.sprite = ProceduralArtFactory.Gradient("veil",
                new Color(0.06f, 0.12f, 0.12f, 1f), GameConstants.DeepInk);

            safeRoot = UiFactory.Stretch(canvas.transform, "SafeAreaRoot");
            safeRoot.gameObject.AddComponent<SafeAreaHandler>();

            GameObject fadeGo = new GameObject("TransitionFader",
                typeof(RectTransform), typeof(CanvasRenderer), typeof(Image), typeof(CanvasGroup));
            RectTransform fadeRect = fadeGo.GetComponent<RectTransform>();
            fadeRect.SetParent(canvas.transform, false);
            fadeRect.anchorMin = Vector2.zero;
            fadeRect.anchorMax = Vector2.one;
            fadeRect.offsetMin = fadeRect.offsetMax = Vector2.zero;
            Image fadeImage = fadeGo.GetComponent<Image>();
            fadeImage.color = GameConstants.DeepInk;
            fadeImage.raycastTarget = false;
            fader = fadeGo.AddComponent<ScreenFader>();
        }

        private void BuildWorld()
        {
            GameObject world = new GameObject("ParallaxWorld");
            parallax = world.AddComponent<ParallaxBackground>();
            parallax.Init();

            GameObject moteGo = new GameObject("AmbientParticles", typeof(RectTransform));
            RectTransform moteLayer = moteGo.GetComponent<RectTransform>();
            moteLayer.SetParent(fullBleed, false);
            moteLayer.anchorMin = Vector2.zero;
            moteLayer.anchorMax = Vector2.one;
            moteLayer.offsetMin = moteLayer.offsetMax = Vector2.zero;
            particles = moteGo.AddComponent<AmbientParticles>();
            particles.Init(moteLayer, campaign.ChapterIndex);
        }

        private void BuildScreens()
        {
            titleScreen = CreateScreen("TitleScreen");
            mainScreen = CreateScreen("MainMenuScreen");
            chapterScreen = CreateScreen("ChapterSelectScreen");
            settingsScreen = CreateScreen("SettingsScreen");
            creditsScreen = CreateScreen("CreditsScreen");
            puzzleScreen = CreateScreen("PuzzleScreen");
            overlayScreen = CreateScreen("OverlayScreen");

            BuildTitle();
            mainMenu = mainScreen.gameObject.AddComponent<MainMenuController>();
            mainMenu.Setup(mainScreen);
            chapterSelect = chapterScreen.gameObject.AddComponent<ChapterSelectController>();
            chapterSelect.Setup(chapterScreen);
            settings = settingsScreen.gameObject.AddComponent<SettingsController>();
            settings.Setup(settingsScreen);
            credits = creditsScreen.gameObject.AddComponent<CreditsController>();
            credits.Setup(creditsScreen);

            puzzle = puzzleScreen.gameObject.AddComponent<PuzzleController>();
            puzzle.Setup(puzzleScreen);
            hud = puzzleScreen.gameObject.AddComponent<HUDController>();
            hud.Setup(puzzleScreen);

            overlay = overlayScreen.gameObject.AddComponent<OverlayController>();
            overlay.Setup(overlayScreen);
        }

        private RectTransform CreateScreen(string name)
        {
            return UiFactory.Stretch(safeRoot, name);
        }

        private void BuildTitle()
        {
            UiFactory.CreateImage(titleScreen, "SplashVeil", new Color(0.01f, 0.02f, 0.025f, 0.12f));

            RectTransform area = UiFactory.Centered(titleScreen, "TitleArea", new Vector2(1240f, 430f), new Vector2(0f, 110f));
            Text title = UiFactory.CreateText(area, "Title", "ROOTED ECHOES", 78, GameConstants.Paper,
                TextAnchor.MiddleCenter, FontStyle.Bold);
            title.rectTransform.anchorMin = new Vector2(0f, 0.58f);
            title.rectTransform.anchorMax = new Vector2(1f, 1f);
            title.rectTransform.offsetMin = title.rectTransform.offsetMax = Vector2.zero;

            Text subtitle = UiFactory.CreateText(area, "Subtitle", "a quiet puzzle dream", 36, GameConstants.Gold);
            subtitle.rectTransform.anchorMin = new Vector2(0f, 0.40f);
            subtitle.rectTransform.anchorMax = new Vector2(1f, 0.58f);
            subtitle.rectTransform.offsetMin = subtitle.rectTransform.offsetMax = Vector2.zero;

            Text author = UiFactory.CreateText(area, "Author", "© Nasser", 28, GameConstants.MutedPaper);
            author.rectTransform.anchorMin = new Vector2(0f, 0.28f);
            author.rectTransform.anchorMax = new Vector2(1f, 0.40f);
            author.rectTransform.offsetMin = author.rectTransform.offsetMax = Vector2.zero;

            // Bottom loading indicator: it makes the animated splash feel like
            // an intentional intro instead of a frozen video.
            RectTransform track = UiFactory.Centered(titleScreen, "LoadingTrack",
                new Vector2(760f, 20f), new Vector2(0f, -400f));
            Image trackImage = UiFactory.CreateImage(track, "Background",
                new Color(0.02f, 0.04f, 0.05f, 0.88f),
                ProceduralArtFactory.RoundedRect("loading-track", Color.white, 96, 10f), false);
            trackImage.type = Image.Type.Sliced;

            loadingFill = UiFactory.CreateImage(track, "Fill", GameConstants.Gold,
                ProceduralArtFactory.RoundedRect("loading-fill", Color.white, 96, 10f), false);
            loadingFill.type = Image.Type.Sliced;
            loadingFill.rectTransform.anchorMin = Vector2.zero;
            loadingFill.rectTransform.anchorMax = new Vector2(0f, 1f);
            loadingFill.rectTransform.offsetMin = loadingFill.rectTransform.offsetMax = Vector2.zero;

            RectTransform labelArea = UiFactory.Centered(titleScreen, "LoadingLabel",
                new Vector2(900f, 56f), new Vector2(0f, -348f));
            loadingText = UiFactory.CreateText(labelArea, "Text", "جارٍ التحميل...  0%",
                28, GameConstants.MutedPaper);

            UiFactory.CreateButton(titleScreen, "Begin", "Touch to begin", ExitTitleWhenReady,
                new Color(0.76f, 0.66f, 0.42f, 0.96f), new Vector2(520f, 92f),
                new Vector2(0f, -300f), new Vector2(0.5f, 0.5f), 36);
        }

        private void WireEvents()
        {
            mainMenu.OnContinue = () => Go(() =>
            {
                // Fresh install: no saved journey yet, so start from stage 1
                // instead of leaving the button disabled with no explanation.
                if (!SaveManager.HasJourney()) campaign.StartChapter(0);
                else campaign.LoadLastPosition();
                StartPuzzleImmediate(campaign.ChapterIndex, campaign.StageIndex);
            });
            mainMenu.OnNewJourney = () => Go(() =>
            {
                SaveManager.ResetAll();
                campaign.LoadLastPosition();
                RefreshMenus();
                ShowMainImmediate();
            });
            mainMenu.OnChapters = () => Go(() => { chapterSelect.Refresh(); ShowScreen(chapterScreen); });
            mainMenu.OnSettings = () => Go(() => ShowScreen(settingsScreen));
            mainMenu.OnCredits = () => Go(() => ShowScreen(creditsScreen));

            chapterSelect.OnChapterSelected = chapter => Go(() => StartChapterImmediate(chapter));
            chapterSelect.OnBack = () => Go(ShowMainImmediate);
            settings.OnBack = () => Go(ShowMainImmediate);
            credits.OnBack = () => Go(ShowMainImmediate);

            hud.OnPause = () =>
            {
                nextAction = NextAction.None;
                overlay.ShowPause(campaign.ProgressLabel());
            };
            hud.OnReset = () => puzzle.ResetPuzzle();
            hud.OnHint = () => puzzle.ShowHint();
            hud.OnMute = () =>
            {
                AudioController.Instance?.ToggleMute();
                hud.SetInfo(GameConstants.ChapterTitles[campaign.ChapterIndex], campaign.StageIndex,
                    GameConstants.StagesPerChapter);
            };

            overlay.OnResume = () => overlay.Hide();
            overlay.OnMenu = () => Go(ShowMainImmediate);
            overlay.OnNext = () => Go(() =>
            {
                overlay.Hide();
                switch (nextAction)
                {
                    case NextAction.NextStage:
                        StartPuzzleImmediate(campaign.ChapterIndex, campaign.StageIndex);
                        break;
                    case NextAction.NextChapter:
                        campaign.AdvanceToNextChapter();
                        StartPuzzleImmediate(campaign.ChapterIndex, campaign.StageIndex);
                        break;
                    default:
                        ShowMainImmediate();
                        break;
                }
            });
        }

        private void ShowTitleScreen()
        {
            titleExitStarted = false;
            parallax.SetMenuArtwork();
            AudioController.Instance?.SetMusicMenu();
            SetLoadingProgress(0f);
            ShowScreen(titleScreen);
            fader.FadeIn(0.6f);
            StartCoroutine(LoadingRoutine());
            StartCoroutine(LoadingWatchdog());
        }

        private IEnumerator LoadingRoutine()
        {
            float start = Time.unscaledTime;

            // Let the first animated frame render, then advance the indicator
            // through the real warm-up steps. No fake multi-minute delay.
            yield return null;
            SetLoadingProgress(0.22f);
            ArtLibrary.Title();
            yield return null;

            SetLoadingProgress(0.48f);
            for (int i = 0; i < GameConstants.ChapterCount; i++)
                ArtLibrary.Chapter(i);
            yield return null;

            SetLoadingProgress(0.72f);
            // Chapter modules already generated their 60-stage tables in Awake.
            yield return null;

            float elapsed = Time.unscaledTime - start;
            if (elapsed < MinSplashSeconds)
                yield return new WaitForSecondsRealtime(MinSplashSeconds - elapsed);

            SetLoadingProgress(1f);
            yield return new WaitForSecondsRealtime(0.2f);
            ExitTitleWhenReady();
        }

        /// <summary>Hard cap: the menu must appear within 15 seconds.</summary>
        private IEnumerator LoadingWatchdog()
        {
            float start = Time.unscaledTime;
            while (!titleExitStarted && Time.unscaledTime - start < MaxSplashSeconds)
                yield return null;

            if (!titleExitStarted)
            {
                SetLoadingProgress(1f);
                ExitTitleWhenReady();
            }
        }

        private void ExitTitleWhenReady()
        {
            if (titleExitStarted) return;
            titleExitStarted = true;
            Go(ShowMainImmediate);
        }

        private void SetLoadingProgress(float value)
        {
            float progress = Mathf.Clamp01(value);
            if (loadingFill != null)
                loadingFill.rectTransform.anchorMax = new Vector2(progress, 1f);
            if (loadingText != null)
                loadingText.text = "جارٍ التحميل...  " + Mathf.RoundToInt(progress * 100f) + "%";
        }

        private void Go(System.Action action)
        {
            if (fader == null) action();
            else fader.Transition(action);
        }

        private void ShowScreen(RectTransform screen)
        {
            RectTransform[] all = { titleScreen, mainScreen, chapterScreen, settingsScreen, creditsScreen, puzzleScreen };
            foreach (RectTransform rt in all)
                if (rt != null) rt.gameObject.SetActive(rt == screen);

            if (screen != overlayScreen && overlay != null) overlay.Hide();
        }

        private void ShowMainImmediate()
        {
            parallax.SetMenuArtwork();
            AudioController.Instance?.SetMusicMenu();
            SetVeilTint(Color.white, 0.14f);
            RefreshMenus();
            ShowScreen(mainScreen);
        }

        private void SetVeilTint(Color accent, float alpha)
        {
            if (artworkBackground == null) return;
            Color tint = Color.Lerp(Color.white, accent, 0.28f);
            tint.a = alpha;
            artworkBackground.color = tint;
        }

        private void RefreshMenus()
        {
            if (mainMenu != null) mainMenu.Refresh();
            if (chapterSelect != null) chapterSelect.Refresh();
        }

        private void StartChapterImmediate(int chapter)
        {
            campaign.StartChapter(chapter);
            StartPuzzleImmediate(chapter, 0);
        }

        private void StartPuzzleImmediate(int chapter, int stage)
        {
            if (!SaveManager.IsChapterUnlocked(chapter)) return;

            campaign.StartStage(chapter, stage);
            SetPalette(chapter);
            AudioController.Instance?.SetMusicChapter(chapter);
            ShowScreen(puzzleScreen);
            hud.SetInfo(GameConstants.ChapterTitles[chapter], stage, GameConstants.StagesPerChapter);

            PuzzleChapterController chapterController = chapters[Mathf.Clamp(chapter, 0, chapters.Length - 1)];
            puzzle.Initialize(chapter, stage, chapterController.Stages, OnPuzzleSolved);
        }

        private void SetPalette(int chapter)
        {
            parallax.SetPalette(chapter);
            particles.SetPalette(chapter);
            Color accent = GameConstants.ChapterPalettes[Mathf.Clamp(chapter, 0, GameConstants.ChapterCount - 1)];
            SetVeilTint(accent, 0.17f);
        }

        private void OnPuzzleSolved()
        {
            int solvedChapter = campaign.ChapterIndex;
            int solvedStage = campaign.StageIndex;
            bool chapterFinished = campaign.CompleteCurrentStage();
            string progress = campaign.ProgressLabel();
            RefreshMenus();

            if (chapterFinished && solvedChapter == GameConstants.ChapterCount - 1)
            {
                nextAction = NextAction.MainMenu;
                overlay.ShowFinale(progress);
            }
            else if (chapterFinished)
            {
                nextAction = NextAction.NextChapter;
                overlay.ShowChapterComplete(solvedChapter, progress);
            }
            else
            {
                nextAction = NextAction.NextStage;
                overlay.ShowStageComplete(solvedStage, progress);
            }
        }

        private void OnApplicationPause(bool paused)
        {
            if (paused) SaveManager.Save();
        }

        private void OnApplicationQuit()
        {
            SaveManager.Save();
        }
    }
}
