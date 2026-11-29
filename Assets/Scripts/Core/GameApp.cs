using System;
using System.Collections;
using RootedEchoes.Art;
using RootedEchoes.Rooms;
using RootedEchoes.UI;
using RootedEchoes.World;
using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.UI;

namespace RootedEchoes.Core
{
    /// <summary>
    /// Single-scene coordinator for the first-person room adventure. It builds
    /// the native UI, the animated title splash, all menus and the room view,
    /// then routes chapter / room / overlay transitions.
    /// </summary>
    public sealed class GameApp : MonoBehaviour
    {
        public static GameApp Instance { get; private set; }

        private enum NextAction { None, NextRoom, NextChapter, MainMenu }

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
        private RectTransform roomScreen;
        private RectTransform overlayScreen;
        private bool roomBuilt;

        private MainMenuController mainMenu;
        private ChapterSelectController chapterSelect;
        private SettingsController settings;
        private CreditsController credits;
        private RoomController3D room;
        private OverlayController overlay;

        private NextAction nextAction;
        private Image loadingFill;
        private Text loadingText;
        private bool titleExitStarted;
        private float appStartTime;

        // The animated splash stays, but the menu is guaranteed within 9 seconds.
        private const float MinSplashSeconds = 3.4f;
        private const float MaxSplashSeconds = 9f;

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

            // A single failing subsystem must never leave the player staring at
            // a green camera clear colour while music loops forever.
            try { AudioController.Create(gameObject).ApplySettings(SaveManager.Profile.settings); }
            catch (Exception e) { Debug.LogException(e); }
            try { BuildCanvas(); }
            catch (Exception e) { Debug.LogException(e); }
            try { BuildWorld(); }
            catch (Exception e) { Debug.LogException(e); }
            try { BuildScreens(); }
            catch (Exception e) { Debug.LogException(e); }
            try { WireEvents(); }
            catch (Exception e) { Debug.LogException(e); }
            ShowTitleScreen();
        }

        private void BuildCanvas()
        {
            canvas = UiFactory.CreateCanvas("NativeCanvas");

            // uGUI buttons need an EventSystem; without it no tap ever fires.
            if (FindFirstObjectByType<EventSystem>() == null)
                new GameObject("EventSystem", typeof(EventSystem), typeof(StandaloneInputModule));

            fullBleed = UiFactory.Stretch(canvas.transform, "FullBleedArtwork");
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
            UiFactory.Fill(fadeRect);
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
            UiFactory.Fill(moteLayer);
            particles = moteGo.AddComponent<AmbientParticles>();
            particles.Init(moteLayer, campaign != null ? campaign.ChapterIndex : 0);
        }

        private void BuildScreens()
        {
            titleScreen = CreateScreen("TitleScreen");
            mainScreen = CreateScreen("MainMenuScreen");
            chapterScreen = CreateScreen("ChapterSelectScreen");
            settingsScreen = CreateScreen("SettingsScreen");
            creditsScreen = CreateScreen("CreditsScreen");
            roomScreen = CreateScreen("RoomScreen");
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
            // RoomWorld3D is built lazily on first entry: heavy 3D materials
            // can never delay the splash or trap the player on it.
            overlay = overlayScreen.gameObject.AddComponent<OverlayController>();
            overlay.Setup(overlayScreen);
        }

        private RectTransform CreateScreen(string name)
        {
            return UiFactory.Stretch(safeRoot, name);
        }

        private void BuildTitle()
        {
            Image veil = UiFactory.CreateImage(titleScreen, "SplashVeil",
                new Color(0.015f, 0.03f, 0.035f, 0.52f));
            veil.raycastTarget = false;

            RectTransform area = UiFactory.Centered(titleScreen, "TitleArea",
                new Vector2(1240f, 460f), new Vector2(0f, 255f));
            Text title = UiFactory.CreateText(area, "Title", "HIDDEN ROOMS", 78, GameConstants.Paper,
                TextAnchor.MiddleCenter, FontStyle.Bold);
            title.rectTransform.anchorMin = new Vector2(0f, 0.64f);
            title.rectTransform.anchorMax = new Vector2(1f, 1f);
            title.rectTransform.offsetMin = title.rectTransform.offsetMax = Vector2.zero;

            Text arabic = UiFactory.CreateText(area, "ArabicTitle", "الغرف المخفية", 48, GameConstants.Gold);
            arabic.rectTransform.anchorMin = new Vector2(0f, 0.44f);
            arabic.rectTransform.anchorMax = new Vector2(1f, 0.64f);
            arabic.rectTransform.offsetMin = arabic.rectTransform.offsetMax = Vector2.zero;

            Text subtitle = UiFactory.CreateText(area, "Subtitle", "a first-person puzzle journey", 32, GameConstants.Paper);
            subtitle.rectTransform.anchorMin = new Vector2(0f, 0.27f);
            subtitle.rectTransform.anchorMax = new Vector2(1f, 0.44f);
            subtitle.rectTransform.offsetMin = subtitle.rectTransform.offsetMax = Vector2.zero;

            Text author = UiFactory.CreateText(area, "Author", "© Nasser", 26, GameConstants.MutedPaper);
            author.rectTransform.anchorMin = new Vector2(0f, 0.12f);
            author.rectTransform.anchorMax = new Vector2(1f, 0.27f);
            author.rectTransform.offsetMin = author.rectTransform.offsetMax = Vector2.zero;

            RectTransform loadingPanel = UiFactory.Centered(titleScreen, "LoadingPanel",
                new Vector2(1060f, 240f), new Vector2(0f, -335f));
            Image loadingBg = UiFactory.CreatePanel(loadingPanel, "LoadingPanelBg",
                new Color(0.015f, 0.045f, 0.05f, 0.94f), 28f);
            loadingBg.raycastTarget = false;

            Text heading = UiFactory.CreateText(loadingPanel, "LoadingHeading",
                Localization.T("loading_heading"), 40, GameConstants.Gold,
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
                Localization.F("loading") + "  0%", 32, GameConstants.Paper);
            loadingText.rectTransform.anchorMin = new Vector2(0.05f, 0.04f);
            loadingText.rectTransform.anchorMax = new Vector2(0.95f, 0.32f);
            loadingText.rectTransform.offsetMin = loadingText.rectTransform.offsetMax = Vector2.zero;

            UiFactory.CreateButton(titleScreen, "Skip", Localization.T("skip"), ExitTitleWhenReady,
                new Color(0.76f, 0.66f, 0.42f, 0.96f), new Vector2(440f, 84f),
                new Vector2(0f, -125f), new Vector2(0.5f, 0.5f), 34);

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
                if (SaveManager.Profile != null && SaveManager.Profile.completedAll)
                {
                    overlay.ShowFinale(campaign.ProgressLabel());
                    return;
                }

                if (!SaveManager.HasJourney()) campaign.StartChapter(0);
                else campaign.LoadLastPosition();
                StartRoomImmediate(campaign.ChapterIndex, campaign.StageIndex);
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
            settings.OnLanguageChanged = () => Go(() =>
            {
                if (mainMenu != null) mainMenu.Setup(mainScreen);
                if (chapterSelect != null) chapterSelect.Setup(chapterScreen);
                if (credits != null) credits.Setup(creditsScreen);
                if (settings != null) settings.Setup(settingsScreen);
                if (overlay != null) overlay.Setup(overlayScreen);
                RefreshMenus();
                ShowScreen(settingsScreen);
            });
            credits.OnBack = () => Go(ShowMainImmediate);

            overlay.OnResume = () => overlay.Hide();
            overlay.OnMenu = () => Go(ShowMainImmediate);
            overlay.OnNext = () => Go(() =>
            {
                overlay.Hide();
                switch (nextAction)
                {
                    case NextAction.NextRoom:
                        StartRoomImmediate(campaign.ChapterIndex, campaign.StageIndex);
                        break;
                    case NextAction.NextChapter:
                        campaign.AdvanceToNextChapter();
                        StartRoomImmediate(campaign.ChapterIndex, campaign.StageIndex);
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
            if (titleScreen == null)
            {
                titleExitStarted = true;
                if (fader != null) fader.ShowImmediately();
                ShowMainImmediate();
                return;
            }
            if (parallax != null) parallax.SetMenuArtwork();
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
            yield return null;
            SetLoadingProgress(0.22f);
            ArtLibrary.Title();
            yield return null;

            SetLoadingProgress(0.48f);
            for (int i = 0; i < GameConstants.ChapterCount; i++)
                ArtLibrary.Chapter(i);
            yield return null;

            SetLoadingProgress(0.72f);
            yield return null;

            float elapsed = Time.unscaledTime - start;
            if (elapsed < MinSplashSeconds)
                yield return new WaitForSecondsRealtime(MinSplashSeconds - elapsed);

            SetLoadingProgress(1f);
            yield return new WaitForSecondsRealtime(0.2f);
            ExitTitleWhenReady();
        }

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

            // Never rely on a fade coroutine for the escape hatch.
            if (Time.unscaledTime - appStartTime >= MaxSplashSeconds)
            {
                if (fader != null) fader.ShowImmediately();
                ShowMainImmediate();
                return;
            }
            Go(ShowMainImmediate);
        }

        private void SetLoadingProgress(float value)
        {
            float progress = Mathf.Clamp01(value);
            if (loadingFill != null)
                loadingFill.rectTransform.anchorMax = new Vector2(progress, 1f);
            if (loadingText != null)
                loadingText.text = Localization.F("loading") + "  " + Mathf.RoundToInt(progress * 100f) + "%";
        }

        private void Go(System.Action action)
        {
            if (fader == null) action();
            else fader.Transition(action);
        }

        private void ShowScreen(RectTransform screen)
        {
            RectTransform[] all = { titleScreen, mainScreen, chapterScreen, settingsScreen, creditsScreen, roomScreen };
            foreach (RectTransform rt in all)
                if (rt != null) rt.gameObject.SetActive(rt == screen);

            if (screen != overlayScreen && overlay != null) overlay.Hide();
            bool inRoom = screen == roomScreen;
            if (room != null) room.SetWorldVisible(inRoom);
            if (parallax != null) parallax.gameObject.SetActive(!inRoom);
            if (fullBleed != null) fullBleed.gameObject.SetActive(!inRoom);
        }

        private void ShowMainImmediate()
        {
            if (parallax != null) parallax.SetMenuArtwork();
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
            StartRoomImmediate(chapter, 0);
        }

        /// <summary>Build the 3D world only when a room is actually entered.</summary>
        private bool EnsureRoom()
        {
            if (roomBuilt && room != null) return true;
            try
            {
                room = roomScreen.GetComponent<RoomController3D>();
                if (room == null) room = roomScreen.gameObject.AddComponent<RoomController3D>();
                room.Setup(roomScreen);
                room.OnSolved = OnRoomSolved;
                room.OnMenu = () => Go(ShowMainImmediate);
                roomBuilt = true;
                return true;
            }
            catch (Exception e)
            {
                Debug.LogException(e);
                return false;
            }
        }

        private void StartRoomImmediate(int chapter, int roomIndex)
        {
            if (!SaveManager.IsChapterUnlocked(chapter)) return;
            if (campaign == null) campaign = new CampaignManager();
            if (!EnsureRoom())
            {
                ShowMainImmediate();
                return;
            }

            campaign.StartStage(chapter, roomIndex);
            SetPalette(chapter);
            AudioController.Instance?.SetMusicChapter(chapter);
            ShowScreen(roomScreen);
            room.Enter(chapter, roomIndex);
        }

        private void SetPalette(int chapter)
        {
            if (parallax != null) parallax.SetPalette(chapter);
            if (particles != null) particles.SetPalette(chapter);
            Color accent = GameConstants.ChapterPalettes[Mathf.Clamp(chapter, 0, GameConstants.ChapterCount - 1)];
            SetVeilTint(accent, 0.17f);
        }

        private void OnRoomSolved()
        {
            int solvedChapter = campaign.ChapterIndex;
            int solvedRoom = campaign.StageIndex;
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
                nextAction = NextAction.NextRoom;
                overlay.ShowStageComplete(solvedRoom, progress);
            }
        }

        /// <summary>Independent failsafe for the animated splash.</summary>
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
