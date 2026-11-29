using System;
using System.IO;
using System.Reflection;
using DreamEscape;
using UnityEditor;
using UnityEditor.Build;
using UnityEditor.Build.Reporting;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.SceneManagement;
using UnityEngine.UI;

namespace DreamEscape.Editor
{
    public static class BuildScript
    {
        private const string ScenePath = "Assets/Scenes/Game.unity";
        private const string BundleId = "com.nasser.shadowescape";

        [MenuItem("Dream Escape/Build iOS")]
        public static void PerformIOSBuild()
        {
            AssetDatabase.Refresh(ImportAssetOptions.ForceUpdate);
            ConfigureImports();
            CreateScene();
            ConfigurePlayer();

            string buildPath = Path.GetFullPath(Path.Combine("build", "iOS"));
            if (Directory.Exists(buildPath)) Directory.Delete(buildPath, true);
            Directory.CreateDirectory(buildPath);

            BuildPlayerOptions options = new BuildPlayerOptions();
            options.scenes = new[] { ScenePath };
            options.locationPathName = buildPath;
            options.target = BuildTarget.iOS;
            options.options = BuildOptions.None;

            BuildReport report = BuildPipeline.BuildPlayer(options);
            if (report.summary.result != BuildResult.Succeeded)
                throw new Exception("Unity iOS build failed: " + report.summary.result +
                                    " (" + report.summary.totalErrors + " errors)");

            Debug.Log("Dream Escape Xcode project ready at: " + buildPath);
        }

        private static void ConfigureImports()
        {
            string[] textures = AssetDatabase.FindAssets("t:Texture2D", new[] { "Assets/Resources" });
            for (int i = 0; i < textures.Length; i++)
            {
                string path = AssetDatabase.GUIDToAssetPath(textures[i]);
                TextureImporter importer = AssetImporter.GetAtPath(path) as TextureImporter;
                if (importer == null) continue;

                bool changed = false;
                if (importer.textureType != TextureImporterType.Sprite)
                {
                    importer.textureType = TextureImporterType.Sprite;
                    changed = true;
                }
                if (importer.spriteImportMode != SpriteImportMode.Single)
                {
                    importer.spriteImportMode = SpriteImportMode.Single;
                    changed = true;
                }
                if (!importer.alphaIsTransparency)
                {
                    importer.alphaIsTransparency = true;
                    changed = true;
                }
                if (importer.mipmapEnabled)
                {
                    importer.mipmapEnabled = false;
                    changed = true;
                }
                if (importer.filterMode != FilterMode.Bilinear)
                {
                    importer.filterMode = FilterMode.Bilinear;
                    changed = true;
                }
                if (changed) importer.SaveAndReimport();
            }

            string[] clips = AssetDatabase.FindAssets("t:AudioClip", new[] { "Assets/Resources/Audio" });
            for (int i = 0; i < clips.Length; i++)
            {
                string path = AssetDatabase.GUIDToAssetPath(clips[i]);
                AudioImporter importer = AssetImporter.GetAtPath(path) as AudioImporter;
                if (importer == null) continue;
                AudioImporterSampleSettings settings = importer.defaultSampleSettings;
                settings.loadType = AudioClipLoadType.DecompressOnLoad;
                settings.compressionFormat = AudioCompressionFormat.PCM;
                importer.defaultSampleSettings = settings;
                importer.SetOverrideSampleSettings("iOS", settings);
                importer.SaveAndReimport();
            }

            AssetDatabase.SaveAssets();
            AssetDatabase.Refresh();
        }

        private static void CreateScene()
        {
            string folder = Path.GetDirectoryName(ScenePath);
            if (!string.IsNullOrEmpty(folder) && !Directory.Exists(folder)) Directory.CreateDirectory(folder);

            Scene scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);

            GameObject camGo = new GameObject("Main Camera");
            camGo.tag = "MainCamera";
            camGo.transform.position = new Vector3(0f, 0f, -10f);
            Camera cam = camGo.AddComponent<Camera>();
            cam.orthographic = true;
            cam.orthographicSize = 500f;
            cam.clearFlags = CameraClearFlags.SolidColor;
            cam.backgroundColor = new Color(0.035f, 0.055f, 0.06f, 1f);
            camGo.AddComponent<AudioListener>();

            GameObject canvasGo = new GameObject("Canvas", typeof(Canvas), typeof(CanvasScaler), typeof(GraphicRaycaster));
            Canvas canvas = canvasGo.GetComponent<Canvas>();
            canvas.renderMode = RenderMode.ScreenSpaceOverlay;
            canvas.sortingOrder = 100;
            CanvasScaler scaler = canvasGo.GetComponent<CanvasScaler>();
            scaler.uiScaleMode = CanvasScaler.ScaleMode.ScaleWithScreenSize;
            scaler.referenceResolution = new Vector2(1920f, 1080f);
            scaler.screenMatchMode = CanvasScaler.ScreenMatchMode.MatchWidthOrHeight;
            scaler.matchWidthOrHeight = 0.5f;

            new GameObject("EventSystem", typeof(EventSystem), typeof(StandaloneInputModule));

            GameObject bootstrap = new GameObject("Bootstrap");
            bootstrap.AddComponent<AudioController>();
            bootstrap.AddComponent<StoreController>();
            bootstrap.AddComponent<GameApp>();

            EditorSceneManager.MarkSceneDirty(scene);
            EditorSceneManager.SaveScene(scene, ScenePath);
            EditorBuildSettings.scenes = new[] { new EditorBuildSettingsScene(ScenePath, true) };
        }

        private static void ConfigurePlayer()
        {
            PlayerSettings.companyName = "Nasser";
            PlayerSettings.productName = "Dream Escape";
            PlayerSettings.bundleVersion = "1.0.0";
            PlayerSettings.iOS.buildNumber = "1";
            PlayerSettings.SetApplicationIdentifier(NamedBuildTarget.iOS, BundleId);

            PlayerSettings.defaultScreenOrientation = ScreenOrientation.LandscapeLeft;
            PlayerSettings.allowedAutorotateToLandscapeLeft = true;
            PlayerSettings.allowedAutorotateToLandscapeRight = true;
            PlayerSettings.allowedAutorotateToPortrait = false;
            PlayerSettings.allowedAutorotateToPortraitUpsideDown = false;
            PlayerSettings.statusBarHidden = true;

            SetStaticProperty(typeof(PlayerSettings), "activeInputHandler", 2);
            SetStaticProperty(typeof(PlayerSettings.iOS), "targetOSVersionString", "16.0");

            Texture2D icon = AssetDatabase.LoadAssetAtPath<Texture2D>("Assets/Resources/AppIcon.png");
            if (icon != null) PlayerSettings.SetIconsForTargetGroup(BuildTargetGroup.iOS, new[] { icon });
        }

        private static void SetStaticProperty(Type type, string name, object value)
        {
            PropertyInfo property = type.GetProperty(name,
                BindingFlags.Static | BindingFlags.Public | BindingFlags.NonPublic);
            if (property == null || !property.CanWrite) return;
            try { property.SetValue(null, value, null); }
            catch (Exception e) { Debug.LogWarning("Could not set " + name + ": " + e.Message); }
        }
    }
}
