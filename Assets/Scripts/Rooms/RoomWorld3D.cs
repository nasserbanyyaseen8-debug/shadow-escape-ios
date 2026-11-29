using System.Collections;
using RootedEchoes.Core;
using RootedEchoes.UI;
using UnityEngine;
using UnityEngine.Networking;

namespace RootedEchoes.Rooms
{
    /// <summary>
    /// Original real-time 3D room. Every surface is built from Unity primitives
    /// with procedurally generated PBR-style materials, so nothing is copied
    /// from another game. The camera physically moves in for close inspection.
    /// </summary>
    public sealed class RoomWorld3D : MonoBehaviour
    {
        private static readonly string[] Glyphs = { "I", "II", "III", "IV" };

        public System.Action<string> OnHotspot;

        private GameObject root;
        private Camera viewCamera;
        private Material wallMat;
        private Material woodMat;
        private Material darkWoodMat;
        private Material metalMat;
        private Material stoneMat;
        private Material fabricMat;
        private Material paperMat;
        private Material glowMat;

        private readonly Transform[] dialPivots = new Transform[3];
        private readonly TextMesh[] dialTexts = new TextMesh[3];
        private readonly int[] dialValues = new int[3];
        private readonly int[] dialTargets = new int[3];
        private readonly Vector3[] focusPositions = new Vector3[5];
        private readonly Vector3[] focusLooks = new Vector3[5];

        private Transform doorPivot;
        private Coroutine cameraRoutine;
        private Coroutine hiResRoutine;
        private UnityWebRequest hiResRequest;
        private Texture2D hiResTexture;
        private Vector3 homePosition;
        private Quaternion homeRotation;
        private bool built;

        private static int FocusIndex(string id)
        {
            switch (id)
            {
                case "hidden": return 0;
                case "sourceA": return 1;
                case "sourceB": return 2;
                case "note": return 3;
                default: return 4;
            }
        }

        public void Init(Camera camera)
        {
            viewCamera = camera != null ? camera : Camera.main;
            root = new GameObject("RoomGeometry");
            root.transform.SetParent(transform, false);
            CreateMaterials();

            homePosition = new Vector3(0f, 1.62f, -4.55f);
            homeRotation = Quaternion.LookRotation(new Vector3(0f, 1.42f, 0.4f) - homePosition);
            if (viewCamera != null)
            {
                viewCamera.transform.position = homePosition;
                viewCamera.transform.rotation = homeRotation;
            }

            focusPositions[0] = new Vector3(-0.8f, 0.62f, -2.55f);
            focusLooks[0] = new Vector3(-0.8f, 0.04f, -1.1f);
            focusPositions[1] = new Vector3(-2.55f, 1.30f, -0.35f);
            focusLooks[1] = new Vector3(-2.75f, 0.98f, 1.75f);
            focusPositions[2] = new Vector3(3.00f, 1.82f, -0.35f);
            focusLooks[2] = new Vector3(3.00f, 1.88f, 1.75f);
            focusPositions[3] = new Vector3(1.80f, 1.38f, -0.85f);
            focusLooks[3] = new Vector3(1.80f, 1.06f, 0.18f);
            focusPositions[4] = new Vector3(0f, 1.92f, 0.05f);
            focusLooks[4] = new Vector3(0f, 1.90f, 1.95f);

            built = true;
        }

        public void SetVisible(bool visible)
        {
            if (root != null) root.SetActive(visible);
        }

        private void CreateMaterials()
        {
            Shader shader = Shader.Find("Universal Render Pipeline/Lit");
            if (shader == null)
            {
                Material keeper = Resources.Load<Material>("URPLitKeeper");
                if (keeper != null) shader = keeper.shader;
            }
            if (shader == null) shader = Shader.Find("Standard");

            wallMat = MakeMaterial(shader, "RoomWall", new Color(0.44f, 0.50f, 0.46f), 0.05f, 0.18f, "plaster");
            woodMat = MakeMaterial(shader, "WarmWood", new Color(0.42f, 0.29f, 0.18f), 0.02f, 0.28f, "wood");
            darkWoodMat = MakeMaterial(shader, "DarkWood", new Color(0.19f, 0.12f, 0.08f), 0.02f, 0.20f, "wood");
            metalMat = MakeMaterial(shader, "AgedBrass", new Color(0.62f, 0.46f, 0.22f), 0.88f, 0.72f, "metal");
            stoneMat = MakeMaterial(shader, "Stone", new Color(0.30f, 0.34f, 0.32f), 0.00f, 0.12f, "stone");
            fabricMat = MakeMaterial(shader, "Velvet", new Color(0.28f, 0.16f, 0.20f), 0.00f, 0.08f, "fabric");
            paperMat = MakeMaterial(shader, "Paper", new Color(0.86f, 0.82f, 0.68f), 0.00f, 0.22f, "paper");
            glowMat = MakeMaterial(shader, "WindowGlow", new Color(0.66f, 0.78f, 0.72f), 0.00f, 0.85f, "plaster");
            glowMat.EnableKeyword("_EMISSION");
            glowMat.SetColor("_EmissionColor", new Color(0.30f, 0.40f, 0.34f));
        }

        private static Material MakeMaterial(Shader shader, string name, Color color,
            float metallic, float smoothness, string pattern)
        {
            var mat = new Material(shader) { name = name };
            mat.SetColor("_BaseColor", color);
            mat.SetFloat("_Metallic", metallic);
            mat.SetFloat("_Smoothness", smoothness);
            mat.SetTexture("_BaseMap", PatternTexture(pattern, color));
            return mat;
        }

        private static Texture2D PatternTexture(string pattern, Color baseColor)
        {
            const int size = 256;
            var tex = new Texture2D(size, size, TextureFormat.RGBA32, true)
            {
                name = "Proc_" + pattern,
                wrapMode = TextureWrapMode.Repeat,
                filterMode = FilterMode.Bilinear
            };
            var pixels = new Color[size * size];
            for (int y = 0; y < size; y++)
            {
                for (int x = 0; x < size; x++)
                {
                    float n = Mathf.PerlinNoise(x * 0.021f + 3.1f, y * 0.021f + 7.7f);
                    float fine = Mathf.PerlinNoise(x * 0.11f, y * 0.11f);
                    float shade = 0.80f + 0.30f * n + 0.06f * fine;
                    if (pattern == "wood")
                        shade = 0.72f + 0.42f * Mathf.PerlinNoise(x * 0.008f, y * 0.16f) + 0.06f * fine;
                    else if (pattern == "metal")
                        shade = 0.86f + 0.22f * Mathf.PerlinNoise(x * 0.28f, y * 0.02f) + 0.04f * fine;
                    else if (pattern == "fabric")
                        shade = 0.70f + 0.46f * fine;
                    else if (pattern == "paper")
                        shade = 0.92f + 0.12f * fine;

                    Color c = baseColor * Mathf.Clamp(shade, 0.45f, 1.25f);
                    c.a = 1f;
                    pixels[y * size + x] = c;
                }
            }
            tex.SetPixels(pixels);
            tex.Apply(true, false);
            return tex;
        }

        private GameObject Box(string name, Transform parent, Vector3 pos, Vector3 scale,
            Material mat, string hitId = null)
        {
            GameObject go = GameObject.CreatePrimitive(PrimitiveType.Cube);
            go.name = name;
            go.transform.SetParent(parent, false);
            go.transform.localPosition = pos;
            go.transform.localScale = scale;
            go.GetComponent<Renderer>().sharedMaterial = mat;

            Collider col = go.GetComponent<Collider>();
            if (string.IsNullOrEmpty(hitId))
            {
                if (col != null) Destroy(col);
            }
            else
            {
                var interact = go.AddComponent<RoomInteractable>();
                interact.id = hitId;
                interact.onClick = FireHotspot;
            }
            return go;
        }

        private GameObject Cylinder(string name, Transform parent, Vector3 pos, Vector3 scale,
            Material mat, string hitId = null)
        {
            GameObject go = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
            go.name = name;
            go.transform.SetParent(parent, false);
            go.transform.localPosition = pos;
            go.transform.localScale = scale;
            go.GetComponent<Renderer>().sharedMaterial = mat;

            Collider col = go.GetComponent<Collider>();
            if (string.IsNullOrEmpty(hitId))
            {
                if (col != null) Destroy(col);
            }
            else
            {
                var interact = go.AddComponent<RoomInteractable>();
                interact.id = hitId;
                interact.onClick = FireHotspot;
            }
            return go;
        }

        private void FireHotspot(string id)
        {
            if (OnHotspot != null) OnHotspot(id);
        }

        public void Build(RoomData room)
        {
            if (!built) Init(viewCamera);
            for (int i = root.transform.childCount - 1; i >= 0; i--)
            {
                Transform stale = root.transform.GetChild(i);
                stale.SetParent(null, false);
                Destroy(stale.gameObject);
            }

            Color accent = GameConstants.ChapterPalettes[Mathf.Clamp(room.chapter, 0, GameConstants.ChapterCount - 1)];
            wallMat.SetColor("_BaseColor", Color.Lerp(new Color(0.40f, 0.44f, 0.41f), accent, 0.28f));

            // Room shell.
            Box("Floor", root.transform, new Vector3(0f, -0.10f, -0.8f), new Vector3(10f, 0.20f, 7.5f), stoneMat);
            Box("Ceiling", root.transform, new Vector3(0f, 4.85f, -0.8f), new Vector3(10f, 0.20f, 7.5f), darkWoodMat);
            Box("BackWall", root.transform, new Vector3(0f, 2.35f, 2.95f), new Vector3(10f, 5f, 0.20f), wallMat);
            Box("LeftWall", root.transform, new Vector3(-5.05f, 2.35f, -0.8f), new Vector3(0.20f, 5f, 7.5f), wallMat);
            Box("RightWall", root.transform, new Vector3(5.05f, 2.35f, -0.8f), new Vector3(0.20f, 5f, 7.5f), wallMat);
            Box("Wainscot", root.transform, new Vector3(0f, 1.05f, 2.82f), new Vector3(9.8f, 2.1f, 0.12f), darkWoodMat);

            // Rug and raised floorboard.
            Box("Rug", root.transform, new Vector3(0f, 0.02f, -0.9f), new Vector3(5.2f, 0.05f, 3.8f), fabricMat);
            Box("RugBorder", root.transform, new Vector3(0f, 0.055f, -0.9f), new Vector3(4.6f, 0.02f, 3.2f), woodMat);
            Box("LooseBoard", root.transform, new Vector3(-0.8f, 0.09f, -1.1f),
                new Vector3(2.1f, 0.13f, 1.25f), woodMat, "hidden");

            // Left drawer / cabinet.
            Box("DrawerBody", root.transform, new Vector3(-2.75f, 0.92f, 2.35f),
                new Vector3(2.4f, 1.8f, 0.75f), darkWoodMat);
            Box("DrawerFront", root.transform, new Vector3(-2.75f, 1.05f, 1.92f),
                new Vector3(2.05f, 0.62f, 0.10f), woodMat, "sourceA");
            Cylinder("DrawerPull", root.transform, new Vector3(-2.75f, 1.02f, 1.83f),
                new Vector3(0.13f, 0.05f, 0.13f), metalMat, "sourceA").transform.localRotation = Quaternion.Euler(90f, 0f, 0f);

            // Right shelf with boxes and vessels.
            Box("ShelfFrame", root.transform, new Vector3(3.05f, 2.05f, 2.34f),
                new Vector3(2.8f, 3.1f, 0.65f), darkWoodMat);
            for (int i = 0; i < 3; i++)
            {
                float y = 1.15f + i * 0.92f;
                Box("ShelfBoard" + i, root.transform, new Vector3(3.05f, y, 1.97f),
                    new Vector3(2.5f, 0.10f, 0.60f), woodMat, "sourceB");
                Box("ShelfBox" + i, root.transform, new Vector3(2.50f + i * 0.42f, y + 0.34f, 1.92f),
                    new Vector3(0.42f, 0.55f, 0.38f), i % 2 == 0 ? woodMat : metalMat, "sourceB");
            }

            // Table and note.
            Box("TableTop", root.transform, new Vector3(1.80f, 0.82f, 0.20f),
                new Vector3(2.3f, 0.14f, 1.4f), woodMat);
            for (int i = -1; i <= 1; i += 2)
                Box("TableLeg" + i, root.transform, new Vector3(1.80f + i * 0.85f, 0.40f, 0.20f),
                    new Vector3(0.14f, 0.78f, 0.14f), darkWoodMat);
            if (room.kind == RoomPuzzleKind.Code)
            {
                Box("Note", root.transform, new Vector3(1.80f, 0.91f, 0.20f),
                    new Vector3(0.78f, 0.025f, 0.58f), paperMat, "note");
                for (int i = 0; i < 3; i++)
                    Box("NoteMark" + i, root.transform, new Vector3(1.58f + i * 0.20f, 0.93f, 0.20f),
                        new Vector3(0.08f, 0.01f, 0.34f), darkWoodMat);
            }

            // Door with frame, hinge and three real rotating dials.
            Box("DoorFrameL", root.transform, new Vector3(-1.02f, 1.85f, 2.81f),
                new Vector3(0.18f, 3.7f, 0.30f), darkWoodMat);
            Box("DoorFrameR", root.transform, new Vector3(1.02f, 1.85f, 2.81f),
                new Vector3(0.18f, 3.7f, 0.30f), darkWoodMat);
            Box("DoorFrameTop", root.transform, new Vector3(0f, 3.66f, 2.81f),
                new Vector3(2.20f, 0.18f, 0.30f), darkWoodMat);

            doorPivot = new GameObject("DoorPivot").transform;
            doorPivot.SetParent(root.transform, false);
            doorPivot.localPosition = new Vector3(-0.90f, 1.78f, 2.72f);
            Box("DoorPanel", doorPivot, new Vector3(0.90f, 0f, 0f),
                new Vector3(1.72f, 3.30f, 0.16f), darkWoodMat, "door");
            Box("DoorInset", doorPivot, new Vector3(0.90f, 0.25f, -0.09f),
                new Vector3(1.25f, 2.10f, 0.05f), woodMat, "door");
            Cylinder("DoorHandle", doorPivot, new Vector3(1.52f, -0.10f, -0.16f),
                new Vector3(0.10f, 0.08f, 0.10f), metalMat, "door").transform.localRotation = Quaternion.Euler(90f, 0f, 0f);

            for (int i = 0; i < 3; i++)
            {
                float x = (i - 1) * 0.52f;
                Transform pivot = new GameObject("DialPivot" + (i + 1)).transform;
                pivot.SetParent(doorPivot, false);
                pivot.localPosition = new Vector3(0.90f + x, 0.42f, -0.14f);
                dialPivots[i] = pivot;

                GameObject dial = Cylinder("Dial" + (i + 1), pivot, Vector3.zero,
                    new Vector3(0.30f, 0.045f, 0.30f), metalMat, "dial" + i);
                dial.transform.localRotation = Quaternion.Euler(90f, 0f, 0f);

                for (int k = 0; k < 4; k++)
                {
                    float a = k * Mathf.PI * 0.5f;
                    Box("Notch", pivot,
                        new Vector3(Mathf.Cos(a) * 0.20f, Mathf.Sin(a) * 0.20f, -0.055f),
                        new Vector3(0.035f, 0.075f, 0.02f), darkWoodMat);
                }

                var textGo = new GameObject("DialGlyph", typeof(TextMesh));
                textGo.transform.SetParent(pivot, false);
                textGo.transform.localPosition = new Vector3(0f, 0f, -0.075f);
                textGo.transform.localRotation = Quaternion.Euler(0f, 180f, 0f);
                TextMesh text = textGo.GetComponent<TextMesh>();
                text.font = UiFactory.Font;
                text.fontSize = 42;
                text.characterSize = 0.012f;
                text.anchor = TextAnchor.MiddleCenter;
                text.alignment = TextAlignment.Center;
                text.color = new Color(0.10f, 0.08f, 0.05f);
                text.text = Glyphs[0];
                dialTexts[i] = text;
            }

            // Window with real light and emissive glass.
            Box("WindowFrame", root.transform, new Vector3(3.15f, 3.20f, 2.80f),
                new Vector3(1.55f, 1.55f, 0.12f), darkWoodMat);
            Box("WindowGlass", root.transform, new Vector3(3.15f, 3.20f, 2.71f),
                new Vector3(1.30f, 1.30f, 0.05f), glowMat);
            Box("WindowBarV", root.transform, new Vector3(3.15f, 3.20f, 2.65f),
                new Vector3(0.07f, 1.34f, 0.06f), darkWoodMat);
            Box("WindowBarH", root.transform, new Vector3(3.15f, 3.20f, 2.65f),
                new Vector3(1.34f, 0.07f, 0.06f), darkWoodMat);

            AddLight("WindowLight", new Vector3(3.1f, 3.1f, 1.4f), new Color(0.62f, 0.78f, 0.68f), 1.35f, 8f);
            AddLight("DoorLight", new Vector3(0f, 3.1f, 1.3f), new Color(0.95f, 0.74f, 0.42f), 1.10f, 6f);
            AddLight("RoomFill", new Vector3(-2.5f, 2.6f, -0.8f), new Color(0.72f, 0.80f, 0.78f), 0.55f, 8f);

            ResetDials();
            doorPivot.localRotation = Quaternion.identity;
            ResetView();

            // High-detail room art is streamed from StreamingAssets only while
            // that room is open, so the IPA carries HD content without loading
            // every texture into memory at startup.
            if (hiResRoutine != null) StopCoroutine(hiResRoutine);
            hiResRoutine = StartCoroutine(LoadHiRes(room.chapter, room.room));
        }

        private IEnumerator LoadHiRes(int chapter, int stage)
        {
            if (hiResRequest != null)
            {
                hiResRequest.Dispose();
                hiResRequest = null;
            }
            if (hiResTexture != null)
            {
                Destroy(hiResTexture);
                hiResTexture = null;
            }

            string path = Application.streamingAssetsPath + "/HiRes/C" +
                          (chapter + 1) + "_R" + (stage + 1).ToString("00") + ".png";
            if (!path.StartsWith("file://")) path = new System.Uri(path).AbsoluteUri;

            using (UnityWebRequest request = UnityWebRequestTexture.GetTexture(path))
            {
                hiResRequest = request;
                yield return request.SendWebRequest();
                if (request.result == UnityWebRequest.Result.Success)
                {
                    Texture2D texture = DownloadHandlerTexture.GetContent(request);
                    if (texture != null)
                    {
                        hiResTexture = texture;
                        if (wallMat != null)
                        {
                            wallMat.SetTexture("_BaseMap", texture);
                            wallMat.mainTexture = texture;
                        }
                    }
                }
                if (hiResRequest == request) hiResRequest = null;
            }
            hiResRoutine = null;
        }

        private void AddLight(string name, Vector3 pos, Color color, float intensity, float range)
        {
            var go = new GameObject(name, typeof(Light));
            go.transform.SetParent(root.transform, false);
            go.transform.localPosition = pos;
            Light light = go.GetComponent<Light>();
            light.type = LightType.Point;
            light.color = color;
            light.intensity = intensity;
            light.range = range;
            light.shadows = LightShadows.None;
        }

        public void Focus(string id)
        {
            int index = FocusIndex(id);
            MoveCamera(focusPositions[index], focusLooks[index]);
        }

        public void ResetView()
        {
            MoveCamera(homePosition, homeRotation * Vector3.forward + homePosition);
        }

        private void MoveCamera(Vector3 pos, Vector3 lookAt)
        {
            Quaternion rot = Quaternion.LookRotation((lookAt - pos).normalized);
            if (cameraRoutine != null) StopCoroutine(cameraRoutine);
            cameraRoutine = StartCoroutine(CameraMove(pos, rot));
        }

        private IEnumerator CameraMove(Vector3 targetPos, Quaternion targetRot)
        {
            if (viewCamera == null) yield break;
            Vector3 startPos = viewCamera.transform.position;
            Quaternion startRot = viewCamera.transform.rotation;
            const float duration = 0.55f;
            float elapsed = 0f;
            while (elapsed < duration)
            {
                elapsed += Time.unscaledDeltaTime;
                float t = Mathf.Clamp01(elapsed / duration);
                float e = t * t * (3f - 2f * t);
                viewCamera.transform.position = Vector3.Lerp(startPos, targetPos, e);
                viewCamera.transform.rotation = Quaternion.Slerp(startRot, targetRot, e);
                yield return null;
            }
            viewCamera.transform.position = targetPos;
            viewCamera.transform.rotation = targetRot;
            cameraRoutine = null;
        }

        public void SetDialTargets(int[] targets)
        {
            for (int i = 0; i < 3; i++)
                dialTargets[i] = targets != null ? Mathf.Clamp(targets[i], 0, Glyphs.Length - 1) : 0;
            ResetDials();
        }

        private void ResetDials()
        {
            for (int i = 0; i < 3; i++)
            {
                dialValues[i] = 0;
                ApplyDial(i);
            }
        }

        public void RotateDial(int index)
        {
            if (index < 0 || index > 2) return;
            dialValues[index] = (dialValues[index] + 1) % Glyphs.Length;
            ApplyDial(index);
            AudioController.Instance?.Tactile("tap");
        }

        private void ApplyDial(int index)
        {
            if (dialPivots[index] == null) return;
            dialPivots[index].localRotation = Quaternion.Euler(0f, 0f, -dialValues[index] * 90f);
            if (dialTexts[index] != null) dialTexts[index].text = Glyphs[dialValues[index]];
        }

        public bool DialsMatch
        {
            get
            {
                for (int i = 0; i < 3; i++)
                    if (dialValues[i] != dialTargets[i]) return false;
                return true;
            }
        }

        public void SetDoorOpen(bool open)
        {
            if (doorPivot == null) return;
            doorPivot.localRotation = Quaternion.Euler(0f, open ? -102f : 0f, 0f);
        }

        public void SetObjectDone(string id, bool done)
        {
            Transform t = FindChild(root.transform, id);
            if (t == null) return;
            if (id == "hidden" || id == "note")
                t.gameObject.SetActive(!done);
            else
            {
                Renderer r = t.GetComponent<Renderer>();
                if (r != null)
                {
                    Color c = r.sharedMaterial == metalMat ? metalMat.GetColor("_BaseColor") : woodMat.GetColor("_BaseColor");
                    r.material.color = done ? Color.Lerp(c, Color.gray, 0.55f) : c;
                }
            }
        }

        private static Transform FindChild(Transform parent, string id)
        {
            string[] names;
            switch (id)
            {
                case "hidden": names = new[] { "LooseBoard" }; break;
                case "sourceA": names = new[] { "DrawerFront" }; break;
                case "sourceB": names = new[] { "ShelfBoard0" }; break;
                case "note": names = new[] { "Note" }; break;
                default: names = new[] { "DoorPanel" }; break;
            }
            for (int i = 0; i < names.Length; i++)
            {
                Transform child = parent.Find(names[i]);
                if (child != null) return child;
            }
            return null;
        }
    }
}
