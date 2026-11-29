using System;
using System.IO;
using RootedEchoes.Core;
using UnityEditor;
using UnityEditor.Build.Reporting;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;
using UnityEngine.SceneManagement;

namespace RootedEchoes.Editor
{
    /// <summary>
    /// Headless CI entry point. Generates URP assets, the single runtime scene,
    /// iOS Player Settings and the Xcode project used by the GitHub workflow.
    /// </summary>
    public static class BuildScript
    {
        private const string ScenePath = "Assets/Scenes/Game.unity";
        private const string SettingsFolder = "Assets/Settings";
        private const string UrpAssetPath = SettingsFolder + "/URP2D.asset";
        private const string RendererPath = SettingsFolder + "/URP2DRenderer.asset";
        private const string BuildPath = "build/iOS";

        [MenuItem("Rooted Echoes/Build iOS")]
        public static void PerformIOSBuild()
        {
            AssetDatabase.Refresh(ImportAssetOptions.ForceUpdate);
            EnsureFolder(SettingsFolder);
            EnsureFolder("Assets/Scenes");

            ConfigureImports();
            CreateUrpAssets();
            CreateScene();
            ConfigurePlayer();

            string fullBuildPath = Path.GetFullPath(BuildPath);
            if (Directory.Exists(fullBuildPath)) Directory.Delete(fullBuildPath, true);
            Directory.CreateDirectory(fullBuildPath);

            var options = new BuildPlayerOptions
            {
                scenes = new[] { ScenePath },
                locationPathName = fullBuildPath,
                target = BuildTarget.iOS,
                options = BuildOptions.None
            };

            BuildReport report = BuildPipeline.BuildPlayer(options);
            if (report.summary.result != BuildResult.Succeeded)
                throw new Exception("Unity iOS build failed: " + report.summary.result +
                                    " (" + report.summary.totalErrors + " errors)");

            // GameCI CLI v0.1.77 validates Unity builds by looking for this
            // exact success marker in the batchmode output. Unity itself only
            // prints "Build succeeded" (without the exclamation mark), so emit
            // it here after confirming the BuildReport result to avoid a false
            // validation failure on an otherwise successful Xcode export.
            Debug.Log("Build succeeded!");
            Debug.Log("Rooted Echoes Xcode project ready at: " + fullBuildPath);
        }

        private static void EnsureFolder(string path)
        {
            if (AssetDatabase.IsValidFolder(path)) return;
            string parent = Path.GetDirectoryName(path);
            string name = Path.GetFileName(path);
            if (!string.IsNullOrEmpty(parent) && !AssetDatabase.IsValidFolder(parent))
                EnsureFolder(parent);
            AssetDatabase.CreateFolder(parent, name);
        }

        private static void ConfigureImports()
        {
            string[] textures = AssetDatabase.FindAssets("t:Texture2D", new[] { "Assets/Resources" });
            foreach (string guid in textures)
            {
                string path = AssetDatabase.GUIDToAssetPath(guid);
                TextureImporter importer = AssetImporter.GetAtPath(path) as TextureImporter;
                if (importer == null) continue;

                bool isIcon = path.EndsWith("AppIcon.png", StringComparison.OrdinalIgnoreCase);
                TextureImporterType targetType = isIcon ? TextureImporterType.Default : TextureImporterType.Sprite;
                bool changed = false;

                if (importer.textureType != targetType)
                {
                    importer.textureType = targetType;
                    changed = true;
                }

                if (!isIcon)
                {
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
            foreach (string guid in clips)
            {
                string path = AssetDatabase.GUIDToAssetPath(guid);
                AudioImporter importer = AssetImporter.GetAtPath(path) as AudioImporter;
                if (importer == null) continue;

                string file = Path.GetFileName(path);
                bool isLongMusic = file.StartsWith("music_", StringComparison.OrdinalIgnoreCase) ||
                                   file.StartsWith("ambient", StringComparison.OrdinalIgnoreCase);

                AudioImporterSampleSettings settings = importer.defaultSampleSettings;
                // Long original loops stream as AAC to keep the IPA reasonable;
                // short tactile feedback stays uncompressed for instant response.
                settings.loadType = isLongMusic
                    ? AudioClipLoadType.Streaming
                    : AudioClipLoadType.DecompressOnLoad;
                settings.compressionFormat = isLongMusic
                    ? AudioCompressionFormat.AAC
                    : AudioCompressionFormat.PCM;
                settings.quality = isLongMusic ? 0.65f : 1f;
                importer.defaultSampleSettings = settings;
                importer.SetOverrideSampleSettings("iOS", settings);
                importer.SaveAndReimport();
            }

            AssetDatabase.SaveAssets();
            AssetDatabase.Refresh();
        }

        private static void CreateUrpAssets()
        {
            Renderer2DData renderer = AssetDatabase.LoadAssetAtPath<Renderer2DData>(RendererPath);
            if (renderer == null)
            {
                renderer = ScriptableObject.CreateInstance<Renderer2DData>();
                renderer.name = "Rooted Echoes 2D Renderer";
                AssetDatabase.CreateAsset(renderer, RendererPath);
            }

            UniversalRenderPipelineAsset asset = AssetDatabase.LoadAssetAtPath<UniversalRenderPipelineAsset>(UrpAssetPath);
            if (asset == null)
            {
                asset = ScriptableObject.CreateInstance<UniversalRenderPipelineAsset>();
                asset.name = "Rooted Echoes URP 2D";
                AssetDatabase.CreateAsset(asset, UrpAssetPath);
            }

            SerializedObject serialized = new SerializedObject(asset);
            SerializedProperty list = serialized.FindProperty("m_RendererDataList");
            if (list != null)
            {
                list.arraySize = 1;
                list.GetArrayElementAtIndex(0).objectReferenceValue = renderer;
            }

            SerializedProperty defaultIndex = serialized.FindProperty("m_DefaultRendererIndex");
            if (defaultIndex != null) defaultIndex.intValue = 0;

            serialized.ApplyModifiedPropertiesWithoutUndo();
            EditorUtility.SetDirty(renderer);
            EditorUtility.SetDirty(asset);

            GraphicsSettings.defaultRenderPipeline = asset;
            QualitySettings.renderPipeline = asset;
            AssetDatabase.SaveAssets();
        }

        private static void CreateScene()
        {
            Scene scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);

            GameObject cameraGo = new GameObject("Main Camera");
            cameraGo.tag = "MainCamera";
            cameraGo.transform.position = new Vector3(0f, 0f, -10f);
            Camera camera = cameraGo.AddComponent<Camera>();
            camera.orthographic = true;
            camera.orthographicSize = 5f;
            camera.clearFlags = CameraClearFlags.SolidColor;
            camera.backgroundColor = GameConstants.DeepInk;
            cameraGo.AddComponent<AudioListener>();

            GameObject lightGo = new GameObject("Global 2D Light");
            Light2D light = lightGo.AddComponent<Light2D>();
            light.lightType = Light2D.LightType.Global;
            light.intensity = 0.92f;
            light.color = new Color(0.90f, 0.96f, 0.92f, 1f);

            GameObject app = new GameObject("GameApp");
            app.AddComponent<GameApp>();

            EditorSceneManager.SaveScene(scene, ScenePath);
        }

        private static void ConfigurePlayer()
        {
            PlayerSettings.companyName = GameConstants.Company;
            PlayerSettings.productName = GameConstants.Product;
            PlayerSettings.bundleVersion = "1.0.0";
            PlayerSettings.iOS.buildNumber = "4";
            PlayerSettings.SetApplicationIdentifier(BuildTargetGroup.iOS, GameConstants.BundleId);
            PlayerSettings.SetApplicationIdentifier(BuildTargetGroup.Android, GameConstants.BundleId);

            // Landscape-only, like the reference game. Rotating between the two
            // landscape directions is allowed; portrait is never offered.
            PlayerSettings.defaultInterfaceOrientation = UIOrientation.LandscapeLeft;
            PlayerSettings.allowedAutorotateToPortrait = false;
            PlayerSettings.allowedAutorotateToPortraitUpsideDown = false;
            PlayerSettings.allowedAutorotateToLandscapeLeft = true;
            PlayerSettings.allowedAutorotateToLandscapeRight = true;
            PlayerSettings.fullScreenMode = FullScreenMode.FullScreenWindow;
            PlayerSettings.defaultScreenWidth = 1920;
            PlayerSettings.defaultScreenHeight = 1080;
            PlayerSettings.runInBackground = true;

            Texture2D icon = AssetDatabase.LoadAssetAtPath<Texture2D>("Assets/Resources/AppIcon.png");
            if (icon != null)
                PlayerSettings.SetIconsForTargetGroup(BuildTargetGroup.iOS, new[] { icon });

            AssetDatabase.SaveAssets();
        }
    }
}
