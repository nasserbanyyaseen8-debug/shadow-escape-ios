using System;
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
    /// Single-scene coordinator. The main menu is the very first thing shown:
    /// there is no intro video, no animated splash and no loading gate.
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

        private void Awake()
        {
            if (Instance != null && Instance != this)
            {
                Destroy(gameObject);
                return;
            }

            Instance = this;
            Application.targetFrameRate = 60;

            try
            {
                SaveManager.Load();
                campaign = new CampaignManager();
                campaign.LoadLastPosition();
            }
            catch (Exception e)
            {
                Debug.LogException(e);
            }
            if (campaign == null) campaign = new CampaignManager();

            // Menu first. Audio and atmosphere are optional extras that start
            // only after the player can already see and tap the real UI.
            try
            {
                BuildCanvas();
                BuildScreens();
                WireEvents();
                if (fader != null) fader.ShowImmediately();
                ShowMainImmediate();
            }
            catch (Exception e)
            {
                Debug.LogException(e);
                ShowEmergency(e);
                return;
            }

            try
            {
                AudioController.Create(gameObject).ApplySettings(SaveManager.Profile.settings);
                AudioController.Instance?.SetMusicMenu();
            }
            catch (Exception e) { Debug.LogException(e); }

            try
            {
                BuildWorld();
                if (parallax != null) parallax.SetMenuArtwork();
            }
            catch (Exception e) { Debug.LogException(e); }
        }

        private void BuildCanvas()
        {
            canvas = UiFactory.CreateCanvas("NativeCanvas");

            if (FindFirstObjectByType<EventSystem>() == null)
                new GameObject("EventSystem", typeof(EventSystem), typeof(StandaloneInputModule));

            fullBleed = UiFactory.Stretch(canvas.transform, "FullBleedArtwork");
            artworkBackground = UiFactory.CreateImage(fullBleed, "AtmosphereVeil",
                new Color(1f, 1f, 1f, 0.10f));
            artworkBackground.sprite = ProceduralArtFactory.Gradient("veil",
                new Color(0.02f, 0.025f, 0.03f, 1f), GameConstants.DeepInk);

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
            mainScreen = CreateScreen("MainMenuScreen");
            chapterScreen = CreateScreen("ChapterSelectScreen");
            settingsScreen = CreateScreen("SettingsScreen");
            creditsScreen = CreateScreen("CreditsScreen");
            roomScreen = CreateScreen("RoomScreen");
            overlayScreen = CreateScreen("OverlayScreen");

            mainMenu = mainScreen.gameObject.AddComponent<MainMenuController>();
            mainMenu.Setup(mainScreen);
            chapterSelect = chapterScreen.gameObject.AddComponent<ChapterSelectController>();
            chapterSelect.Setup(chapterScreen);
            settings = settingsScreen.gameObject.AddComponent<SettingsController>();
            settings.Setup(settingsScreen);
            credits = creditsScreen.gameObject.AddComponent<CreditsController>();
            credits.Setup(creditsScreen);

            // The 3D world is created lazily on first room entry so it can
            // never delay or replace the main menu.
            overlay = overlayScreen.gameObject.AddComponent<OverlayController>();
            overlay.Setup(overlayScreen);
        }

        private RectTransform CreateScreen(string name)
        {
            return UiFactory.Stretch(safeRoot, name);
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

        /// <summary>Visible last resort if even the menu build fails.</summary>
        private void ShowEmergency(Exception error)
        {
            try
            {
                if (FindFirstObjectByType<EventSystem>() == null)
                    new GameObject("EventSystem", typeof(EventSystem), typeof(StandaloneInputModule));

                GameObject go = new GameObject("EmergencyUI", typeof(Canvas), typeof(CanvasScaler), typeof(GraphicRaycaster));
                Canvas c = go.GetComponent<Canvas>();
                c.renderMode = RenderMode.ScreenSpaceOverlay;
                c.sortingOrder = 9999;
                CanvasScaler scaler = go.GetComponent<CanvasScaler>();
                scaler.uiScaleMode = CanvasScaler.ScaleMode.ScaleWithScreenSize;
                scaler.referenceResolution = new Vector2(1920f, 1080f);
                scaler.matchWidthOrHeight = 0.5f;

                GameObject panel = new GameObject("Panel", typeof(RectTransform), typeof(CanvasRenderer), typeof(Image));
                panel.transform.SetParent(go.transform, false);
                RectTransform prt = panel.GetComponent<RectTransform>();
                prt.anchorMin = Vector2.zero;
                prt.anchorMax = Vector2.one;
                prt.offsetMin = prt.offsetMax = Vector2.zero;
                panel.GetComponent<Image>().color = new Color(0.015f, 0.02f, 0.025f, 0.99f);

                GameObject textGo = new GameObject("Message", typeof(RectTransform), typeof(CanvasRenderer), typeof(Text));
                textGo.transform.SetParent(panel.transform, false);
                RectTransform trt = textGo.GetComponent<RectTransform>();
                trt.anchorMin = new Vector2(0.06f, 0.24f);
                trt.anchorMax = new Vector2(0.94f, 0.88f);
                trt.offsetMin = trt.offsetMax = Vector2.zero;
                Text text = textGo.GetComponent<Text>();
                text.font = Resources.GetBuiltinResource<Font>("Arial.ttf");
                text.fontSize = 34;
                text.color = GameConstants.Paper;
                text.alignment = TextAnchor.MiddleCenter;
                text.text = "تعذّر فتح القائمة. اضغط للمحاولة.\n" +
                            (error == null ? string.Empty : error.Message);

                GameObject btnGo = new GameObject("Retry", typeof(RectTransform), typeof(CanvasRenderer), typeof(Image), typeof(Button));
                btnGo.transform.SetParent(panel.transform, false);
                RectTransform brt = btnGo.GetComponent<RectTransform>();
                brt.anchorMin = brt.anchorMax = new Vector2(0.5f, 0.12f);
                brt.sizeDelta = new Vector2(620f, 110f);
                Image bimg = btnGo.GetComponent<Image>();
                bimg.color = GameConstants.Gold;
                Button button = btnGo.GetComponent<Button>();
                button.targetGraphic = bimg;
                button.onClick.AddListener(() =>
                {
                    go.SetActive(false);
                    try { ShowMainImmediate(); }
                    catch (Exception retry)
                    {
                        Debug.LogException(retry);
                        go.SetActive(true);
                        text.text = "أعد تشغيل التطبيق.\n" + retry.Message;
                    }
                });
            }
            catch (Exception e)
            {
                Debug.LogException(e);
            }
        }

        private void Go(Action action)
        {
            if (fader == null) action();
            else fader.Transition(action);
        }

        private void ShowScreen(RectTransform screen)
        {
            RectTransform[] all = { mainScreen, chapterScreen, settingsScreen, creditsScreen, roomScreen };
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
            SetVeilTint(Color.white, 0.10f);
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
            SetVeilTint(accent, 0.13f);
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
