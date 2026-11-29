using System;
using System.Collections;
using System.Collections.Generic;
using System.Text;
using RootedEchoes.Art;
using RootedEchoes.Core;
using RootedEchoes.UI;
using UnityEngine;
using UnityEngine.UI;

namespace RootedEchoes.Puzzles
{
    /// <summary>
    /// Base controller for every multi-stage puzzle. Chapter modules provide data;
    /// this class owns input, state, save/restore, hints, visual feedback and solve checks.
    /// </summary>
    public sealed class PuzzleController : MonoBehaviour
    {
        private sealed class Node
        {
            public Button button;
            public Image image;
            public Text label;
        }

        private readonly List<Node> nodes = new List<Node>();
        private PuzzleStage stage;
        private PuzzleStage[] stages;
        private Action solvedCallback;

        private int chapterIndex;
        private int stageIndex;
        private int progress;
        private int[] states = new int[0];
        private readonly List<int> path = new List<int>();
        private bool reveal;
        private bool completed;
        private Coroutine revealRoutine;

        private Text titleText;
        private Text clueText;
        private Text statusText;
        private Text hintText;
        private Image hintPanel;
        private RectTransform boardArea;
        private RectTransform board;
        private GridLayoutGroup grid;

        public void Setup(RectTransform root)
        {
            RectTransform content = UiFactory.Stretch(root, "PuzzleContent", 70f, 140f, 70f, 150f);

            RectTransform header = UiFactory.CreateRect(content, "Header",
                new Vector2(0f, 1f), new Vector2(1f, 1f), new Vector2(0f, -118f), Vector2.zero);
            titleText = UiFactory.CreateText(header, "Title", string.Empty, 44, GameConstants.Gold,
                TextAnchor.MiddleLeft, FontStyle.Bold);
            titleText.rectTransform.anchorMin = new Vector2(0f, 0.45f);
            titleText.rectTransform.anchorMax = new Vector2(1f, 1f);
            titleText.rectTransform.offsetMin = titleText.rectTransform.offsetMax = Vector2.zero;

            clueText = UiFactory.CreateText(header, "Clue", string.Empty, 28, GameConstants.Paper,
                TextAnchor.MiddleLeft);
            clueText.rectTransform.anchorMin = new Vector2(0f, 0f);
            clueText.rectTransform.anchorMax = new Vector2(1f, 0.48f);
            clueText.rectTransform.offsetMin = clueText.rectTransform.offsetMax = Vector2.zero;

            boardArea = UiFactory.Stretch(content, "BoardArea", 34f, 104f, 34f, 96f);
            board = UiFactory.Centered(boardArea, "Board", Vector2.zero, Vector2.zero);
            board.anchorMin = Vector2.zero;
            board.anchorMax = Vector2.one;
            board.offsetMin = board.offsetMax = Vector2.zero;
            grid = board.gameObject.AddComponent<GridLayoutGroup>();
            grid.childAlignment = TextAnchor.MiddleCenter;
            grid.constraint = GridLayoutGroup.Constraint.FixedColumnCount;
            grid.spacing = new Vector2(12f, 12f);

            RectTransform footer = UiFactory.CreateRect(content, "Footer",
                new Vector2(0f, 0f), new Vector2(1f, 0f), Vector2.zero, new Vector2(0f, 96f));
            statusText = UiFactory.CreateText(footer, "Status", string.Empty, 27, GameConstants.MutedPaper);

            hintPanel = UiFactory.CreatePanel(root, "HintPanel", new Color(0.06f, 0.10f, 0.11f, 0.98f));
            hintPanel.rectTransform.anchorMin = hintPanel.rectTransform.anchorMax = new Vector2(0.5f, 0.5f);
            hintPanel.rectTransform.sizeDelta = new Vector2(880f, 420f);
            hintPanel.rectTransform.anchoredPosition = new Vector2(0f, -120f);

            hintText = UiFactory.CreateText(hintPanel.transform, "HintText", string.Empty, 34, GameConstants.Paper);
            hintText.rectTransform.anchorMin = new Vector2(0.08f, 0.28f);
            hintText.rectTransform.anchorMax = new Vector2(0.92f, 0.92f);
            hintText.rectTransform.offsetMin = hintText.rectTransform.offsetMax = Vector2.zero;

            UiFactory.CreateButton(hintPanel.transform, "CloseHint", "Understood", () => hintPanel.gameObject.SetActive(false),
                new Color(0.28f, 0.38f, 0.35f, 0.96f), new Vector2(460f, 82f),
                new Vector2(0f, 0.11f), new Vector2(0.5f, 0.11f), 32);

            hintPanel.gameObject.SetActive(false);
        }

        public void Initialize(int chapter, int stageToPlay, PuzzleStage[] chapterStages, Action onSolved)
        {
            chapterIndex = chapter;
            stageIndex = stageToPlay;
            stages = chapterStages;
            solvedCallback = onSolved;
            stage = stages[Mathf.Clamp(stageToPlay, 0, stages.Length - 1)];
            completed = false;

            grid.constraintCount = stage.cols;

            // Fit any grid (up to 6x6) inside the landscape board area instead
            // of assuming a portrait-sized cell.
            float cell = 92f;
            if (boardArea != null && boardArea.rect.width > 0f && boardArea.rect.height > 0f)
            {
                float byWidth = (boardArea.rect.width - (stage.cols - 1) * grid.spacing.x - 24f) / stage.cols;
                float byHeight = (boardArea.rect.height - (stage.rows - 1) * grid.spacing.y - 24f) / stage.rows;
                cell = Mathf.Clamp(Mathf.Min(byWidth, byHeight), 48f, 132f);
            }
            grid.cellSize = new Vector2(cell, cell);
            BuildNodes();
            LoadState();
            UpdateVisuals();

            if (titleText != null) titleText.text = "Puzzle " + (stageIndex + 1) + "  ·  " + stage.title;
            if (clueText != null) clueText.text = stage.clue;
            if (hintPanel != null) hintPanel.gameObject.SetActive(false);

            if (stage.mode == PuzzleMode.Memory && string.IsNullOrEmpty(SaveManager.GetStageState(chapterIndex, stageIndex)))
                StartReveal();
        }

        private void BuildNodes()
        {
            for (int i = 0; i < nodes.Count; i++)
                if (nodes[i].button != null) Destroy(nodes[i].button.gameObject);
            nodes.Clear();

            int count = stage.rows * stage.cols;
            for (int i = 0; i < count; i++)
            {
                int index = i;
                Button button = UiFactory.CreateButton(board, "Node" + i, string.Empty,
                    () => OnNodeTap(index),
                    new Color(0.14f, 0.20f, 0.20f, 0.96f),
                    grid.cellSize, Vector2.zero, new Vector2(0.5f, 0.5f), 34);

                Image image = button.GetComponent<Image>();
                Text label = button.GetComponentInChildren<Text>();
                nodes.Add(new Node { button = button, image = image, label = label });
            }
        }

        private void LoadState()
        {
            progress = 0;
            states = new int[stage.rows * stage.cols];
            path.Clear();

            string raw = SaveManager.GetStageState(chapterIndex, stageIndex);
            if (string.IsNullOrEmpty(raw)) return;

            string[] parts = raw.Split(':');
            if (parts.Length != 2) return;

            if (parts[0] == "p")
            {
                if (parts[1].IndexOf(',') < 0)
                    int.TryParse(parts[1], out progress);
                else
                    ParseInto(parts[1], path);
            }
            else if (parts[0] == "s")
            {
                List<int> parsed = new List<int>();
                ParseInto(parts[1], parsed);
                for (int i = 0; i < states.Length && i < parsed.Count; i++)
                    states[i] = Mathf.Clamp(parsed[i], 0, stage.stateCount - 1);
            }
        }

        private void ParseInto(string csv, List<int> target)
        {
            target.Clear();
            if (string.IsNullOrEmpty(csv)) return;
            string[] pieces = csv.Split(',');
            foreach (string piece in pieces)
                if (int.TryParse(piece, out int value)) target.Add(value);
        }

        private static string JoinInts(IList<int> values)
        {
            var sb = new StringBuilder();
            for (int i = 0; i < values.Count; i++)
            {
                if (i > 0) sb.Append(',');
                sb.Append(values[i]);
            }
            return sb.ToString();
        }

        private void SaveState()
        {
            string raw;
            switch (stage.mode)
            {
                case PuzzleMode.CycleMatch:
                case PuzzleMode.PhaseNetwork:
                    raw = "s:" + JoinInts(states);
                    break;
                case PuzzleMode.Path:
                    raw = "p:" + JoinInts(path);
                    break;
                default:
                    raw = "p:" + progress;
                    break;
            }

            SaveManager.SetStageState(chapterIndex, stageIndex, raw);
        }

        private void OnNodeTap(int index)
        {
            if (completed || stage == null) return;

            switch (stage.mode)
            {
                case PuzzleMode.Sequence:
                case PuzzleMode.Memory:
                case PuzzleMode.Synthesis:
                    HandleSequence(index);
                    break;
                case PuzzleMode.CycleMatch:
                    states[index] = (states[index] + 1) % stage.stateCount;
                    AudioController.Instance?.PlaySfx("step");
                    CheckCycle();
                    SaveState();
                    break;
                case PuzzleMode.PhaseNetwork:
                    RotatePhase(index);
                    AudioController.Instance?.PlaySfx("step");
                    CheckCycle();
                    SaveState();
                    break;
                case PuzzleMode.Path:
                    HandlePath(index);
                    break;
            }

            UpdateVisuals();
        }

        private void HandleSequence(int index)
        {
            if (progress >= stage.solution.Length) return;

            if (index == stage.solution[progress])
            {
                progress++;
                AudioController.Instance?.PlaySfx(progress == stage.solution.Length ? "success" : "step");
                if (progress >= stage.solution.Length) Solve();
            }
            else
            {
                progress = 0;
                AudioController.Instance?.PlaySfx("fail");
            }

            SaveState();
        }

        private void HandlePath(int index)
        {
            if (path.Count >= stage.path.Length) return;

            if (index == stage.path[path.Count])
            {
                path.Add(index);
                AudioController.Instance?.PlaySfx("step");
                if (path.Count >= stage.path.Length) Solve();
            }
            else
            {
                path.Clear();
                if (stage.path.Length > 0 && index == stage.path[0])
                    path.Add(index);
                else
                    AudioController.Instance?.PlaySfx("fail");
            }

            SaveState();
        }

        private void RotatePhase(int index)
        {
            int row = index / stage.cols;
            int col = index % stage.cols;
            states[index] = (states[index] + 1) % stage.stateCount;

            int right = row * stage.cols + col + 1;
            if (col + 1 < stage.cols) states[right] = (states[right] + 1) % stage.stateCount;

            int down = (row + 1) * stage.cols + col;
            if (row + 1 < stage.rows) states[down] = (states[down] + 1) % stage.stateCount;
        }

        private void CheckCycle()
        {
            if (stage.solution == null || stage.solution.Length != states.Length) return;
            for (int i = 0; i < states.Length; i++)
                if (states[i] != stage.solution[i]) return;
            Solve();
        }

        private void StartReveal()
        {
            if (revealRoutine != null) StopCoroutine(revealRoutine);
            revealRoutine = StartCoroutine(RevealRoutine());
        }

        private IEnumerator RevealRoutine()
        {
            reveal = true;
            UpdateVisuals();
            yield return new WaitForSecondsRealtime(stage.revealSeconds);
            reveal = false;
            revealRoutine = null;
            UpdateVisuals();
        }

        public void ResetPuzzle()
        {
            progress = 0;
            path.Clear();
            for (int i = 0; i < states.Length; i++) states[i] = 0;
            completed = false;
            reveal = false;
            SaveManager.SetStageState(chapterIndex, stageIndex, string.Empty);
            SaveManager.ResetHintLevels(chapterIndex, stageIndex);
            if (hintPanel != null) hintPanel.gameObject.SetActive(false);
            AudioController.Instance?.PlaySfx("fail");
            if (stage != null && stage.mode == PuzzleMode.Memory) StartReveal();
            UpdateVisuals();
        }

        public void ShowHint()
        {
            if (stage == null) return;
            AudioController.Instance?.PlaySfx("hint");

            if (!SaveManager.Profile.settings.hintMode)
            {
                hintText.text = "Hint Mode is off. Enable it in Settings to receive gentle nudges.";
                hintPanel.gameObject.SetActive(true);
                return;
            }

            int level = SaveManager.NextHintLevel(chapterIndex, stageIndex);
            string[] levels = stage.hintLevels ?? new string[0];
            hintText.text = "Hint " + (level + 1) + " of 3\n\n" +
                            (levels.Length > 0 ? levels[Mathf.Clamp(level, 0, levels.Length - 1)] : "Look closely at the clue.");
            hintPanel.gameObject.SetActive(true);
        }

        private void Solve()
        {
            if (completed) return;
            completed = true;
            AudioController.Instance?.PlaySfx("success");
            if (statusText != null) statusText.text = "The echo settles…";
            solvedCallback?.Invoke();
        }

        private void UpdateVisuals()
        {
            if (stage == null || nodes.Count == 0) return;
            Color accent = GameConstants.ChapterPalettes[Mathf.Clamp(chapterIndex, 0, GameConstants.ChapterCount - 1)];

            for (int i = 0; i < nodes.Count; i++)
            {
                Node node = nodes[i];
                string label;
                Color color;
                Sprite sprite;

                switch (stage.mode)
                {
                    case PuzzleMode.CycleMatch:
                    case PuzzleMode.PhaseNetwork:
                        int state = i < states.Length ? states[i] : 0;
                        label = state.ToString();
                        color = Color.Lerp(GameConstants.DeepInk, accent, 0.32f + state / (float)stage.stateCount * 0.55f);
                        sprite = state % 2 == 0
                            ? ProceduralArtFactory.Circle("node-circle", Color.white)
                            : ProceduralArtFactory.Diamond("node-diamond", Color.white);
                        break;

                    case PuzzleMode.Path:
                        int order = path.IndexOf(i);
                        label = order >= 0 ? (order + 1).ToString() : "·";
                        color = order >= 0 ? GameConstants.Gold : Color.Lerp(GameConstants.DeepInk, accent, 0.30f);
                        sprite = ProceduralArtFactory.Leaf("node-leaf", Color.white);
                        break;

                    case PuzzleMode.Memory:
                        if (reveal)
                        {
                            int orderInAnswer = Array.IndexOf(stage.solution, i);
                            label = orderInAnswer >= 0 ? (orderInAnswer + 1).ToString() : "·";
                            color = orderInAnswer >= 0
                                ? GameConstants.Gold
                                : Color.Lerp(GameConstants.DeepInk, accent, 0.25f);
                        }
                        else
                        {
                            // Mark the actual nodes already tapped, not simply
                            // the first `progress` grid positions.
                            int orderInAnswer = stage.solution != null ? Array.IndexOf(stage.solution, i) : -1;
                            bool tapped = orderInAnswer >= 0 && orderInAnswer < progress;
                            label = tapped ? "*" : (i + 1).ToString();
                            color = tapped ? GameConstants.Gold : Color.Lerp(GameConstants.DeepInk, accent, 0.35f);
                        }
                        sprite = ProceduralArtFactory.Circle("node-circle", Color.white);
                        break;

                    default:
                    {
                        int orderInAnswer = stage.solution != null ? Array.IndexOf(stage.solution, i) : -1;
                        bool tapped = orderInAnswer >= 0 && orderInAnswer < progress;
                        label = tapped ? "*" : (i + 1).ToString();
                        color = tapped ? GameConstants.Gold : Color.Lerp(GameConstants.DeepInk, accent, 0.42f);
                        sprite = i % 3 == 0
                            ? ProceduralArtFactory.Diamond("node-diamond", Color.white)
                            : ProceduralArtFactory.Leaf("node-leaf", Color.white);
                        break;
                    }
                }

                node.label.text = label;
                node.label.color = color.a > 0.7f && color.grayscale > 0.55f
                    ? GameConstants.DeepInk
                    : GameConstants.Paper;
                node.image.sprite = sprite;
                node.image.color = color;
                node.button.interactable = !completed;
            }

            if (statusText != null && stage != null)
            {
                if (completed) statusText.text = "The echo settles…";
                else if (stage.mode == PuzzleMode.CycleMatch || stage.mode == PuzzleMode.PhaseNetwork)
                {
                    int aligned = 0;
                    for (int i = 0; i < states.Length && i < stage.solution.Length; i++)
                        if (states[i] == stage.solution[i]) aligned++;
                    statusText.text = "Aligned " + aligned + " / " + states.Length + "   ·   Progress saves automatically";
                }
                else if (stage.mode == PuzzleMode.Path)
                    statusText.text = "Route " + path.Count + " / " + stage.path.Length + "   ·   Progress saves automatically";
                else
                    statusText.text = "Echoes " + progress + " / " + stage.solution.Length + "   ·   Progress saves automatically";
            }
        }

        private void OnDestroy()
        {
            if (revealRoutine != null) StopCoroutine(revealRoutine);
        }
    }
}
