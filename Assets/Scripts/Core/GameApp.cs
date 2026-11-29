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
        private float appStartTime;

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
            appStartTime = Time.unscaledTime;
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
            // Darken the moving artwork enough that the indicator is readable,
            // while keeping the animated splash visible behind it.
            Image veil = UiFactory.CreateImage(titleScreen, "SplashVeil",
                new Color(0.015f, 0.03f, 0.035f, 0.52f));
            veil.raycastTarget = false;

            RectTransform area = UiFactory.Centered(titleScreen, "TitleArea",
                new Vector2(1240f, 460f), new Vector2(0f, 255f));
            Text title = UiFactory.CreateText(area, "Title", "ROOTED ECHOES", 76, GameConstants.Paper,
                TextAnchor.MiddleCenter, FontStyle.Bold);
            title.rectTransform.anchorMin = new Vector2(0f, 0.64f);
            title.rectTransform.anchorMax = new Vector2(1f, 1f);
            title.rectTransform.offsetMin = title.rectTransform.offsetMax = Vector2.zero;

            Text arabic = UiFactory.CreateText(area, "ArabicTitle", "جذور صامتة", 46, GameConstants.Gold);
            arabic.rectTransform.anchorMin = new Vector2(0f, 0.44f);
            arabic.rectTransform.anchorMax = new Vector2(1f, 0.64f);
            arabic.rectTransform.offsetMin = arabic.rectTransform.offsetMax = Vector2.zero;

            Text subtitle = UiFactory.CreateText(area, "Subtitle", "a quiet puzzle dream", 32, GameConstants.Paper);
            subtitle.rectTransform.anchorMin = new Vector2(0f, 0.27f);
            subtitle.rectTransform.anchorMax = new Vector2(1f, 0.44f);
            subtitle.rectTransform.offsetMin = subtitle.rectTransform.offsetMax = Vector2.zero;

            Text author = UiFactory.CreateText(area, "Author", "© Nasser", 26, GameConstants.MutedPaper);
            author.rectTransform.anchorMin = new Vector2(0f, 0.12f);
            author.rectTransform.anchorMax = new Vector2(1f, 0.27f);
            author.rectTransform.offsetMin = author.rectTransform.offsetMax = Vector2.zero;

            // Unmistakable bottom loading card. Everything here is a native
            // uGUI graphic with its own stretched RectTransform.
            RectTransform loadingPanel = UiFactory.Centered(titleScreen, "LoadingPanel",
                new Vector2(1060f, 240f), new Vector2(0f, -335f));
            Image loadingBg = UiFactory.CreatePanel(loadingPanel, "LoadingPanelBg",
                new Color(0.015f, 0.045f, 0.05f, 0.94f), 28f);
            loadingBg.raycastTarget = false;

            Text heading = UiFactory.CreateText(loadingPanel, "LoadingHeading",
                "جارٍ تجهيز عالم اللعبة...", 40, GameConstants.Gold,
                TextAnchor.MiddleCenter, FontStyle.Bold);
            heading.rectTransform.anchorMin = new Vector2(0.05f, 0.60f);
            heading.rectTransform.anchorMax = new Vector2(0.95f, 0.94f);
            heading.rectTransform.offsetMin = heading.rectTransform.offsetMax = Vector2.zero;

            RectTransform track = UiFactory.CreateRect(loadingPanel, "LoadingTrack",
                new Vector2(0.08f, 0.33f), new Vector2(0.92f, 0.56f), Vector2.zero, Vector2.zero);
            Image trackImage = UiFactory.CreateImage(track, "Background",
                new Color(0.01f, 0.02f, 0.025f, 0.96f),
                ProceduralArtFactory.RoundedRect("loading-track", Color.white, 96, 10f), false);
            trackImage.type = Image.Type.Sliced;

            loadingFill = UiFactory.CreateImage(track, "Fill", GameConstants.Gold,
                ProceduralArtFactory.RoundedRect("loading-fill", Color.white, 96, 10f), false);
            loadingFill.type = Image.Type.Sliced;
            loadingFill.rectTransform.anchorMin = Vector2.zero;
            loadingFill.rectTransform.anchorMax = new Vector2(0f, 1f);
            loadingFill.rectTransform.offsetMin = loadingFill.rectTransform.offsetMax = Vector2.zero;

            loadingText = UiFactory.CreateText(loadingPanel, "LoadingPercent",
                "جارٍ التحميل...  0%", 32, GameConstants.Paper);
            loadingText.rectTransform.anchorMin = new Vector2(0.05f, 0.04f);
            loadingText.rectTransform.anchorMax = new Vector2(0.95f, 0.32f);
            loadingText.rectTransform.offsetMin = loadingText.rectTransform.offsetMax = Vector2.zero;

            UiFactory.CreateButton(titleScreen, "Skip", "اضغط للتخطي", ExitTitleWhenReady,
                new Color(0.76f, 0.66f, 0.42f, 0.96f), new Vector2(440f, 84f),
                new Vector2(0f, -125f), new Vector2(0.5f, 0.5f), 34);

            // Tap anywhere on the splash to skip. Placed first so it never
            // blocks the visible Skip button or the loading card.
            RectTransform tapArea = UiFactory.Stretch(titleScreen, "TapAnywhere");
            Image tapSurface = UiFactory.CreateImage(tapArea, "TapSurface",
                new Color(1f, 1f, 1f, 0f), null, true);
            Button tapButton = tapArea.gameObject.AddComponent<Button>();
            tapButton.targetGraphic = tapSurface;
            tapButton.onClick.AddListener(ExitTitleWhenReady);
            tapArea.SetAsFirstSibling();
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

        /// <summary>
        /// Independent failsafe: even if a warm-up coroutine is interrupted,
        /// the player always reaches the main menu within the 14 second cap.
        /// </summary>
        private void Update()
        {
            if (!titleExitStarted && titleScreen != null && titleScreen.gameObject.activeSelf &&
                Time.unscaledTime - appStartTime >= MaxSplashSeconds)
            {
                SetLoadingProgress(1f);
                ExitTitleWhenReady();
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
