using System;
using UnityEngine;

namespace RootedEchoes.Puzzles
{
    public enum PuzzleMode
    {
        Sequence,      // Trace a clue in order.
        CycleMatch,    // Rotate each node until its state matches the pattern.
        Path,          // Walk an adjacent route through connected nodes.
        PhaseNetwork,  // A tap rotates the node and linked neighbours.
        Memory,        // Brief reveal, then recall.
        Synthesis      // Long combined finale sequence.
    }

    /// <summary>Serialisable, data-driven definition of one sub-puzzle stage.</summary>
    [Serializable]
    public sealed class PuzzleStage
    {
        public string title;
        public string clue;
        public PuzzleMode mode;
        public int rows = 3;
        public int cols = 3;
        public int stateCount = 4;
        public int[] solution = new int[0];
        public int[] path = new int[0];
        public string[] hintLevels = new string[3];
        public float revealSeconds = 1.4f;
    }

    /// <summary>Base class for the five chapter data modules.</summary>
    public abstract class PuzzleChapterController : MonoBehaviour
    {
        private PuzzleStage[] expandedStages;

        public abstract int ChapterIndex { get; }
        public abstract PuzzleStage[] Stages { get; }

        /// <summary>Keeps the hand-authored opening stages and pads the chapter to 60.</summary>
        protected PuzzleStage[] WithGenerated(PuzzleStage[] authored)
        {
            if (expandedStages == null)
                expandedStages = ProceduralPuzzleFactory.Extend(ChapterIndex, authored);
            return expandedStages;
        }

        protected static int[] Grid(int rows, int cols, Func<int, int, int> formula)
        {
            var values = new int[rows * cols];
            for (int r = 0; r < rows; r++)
                for (int c = 0; c < cols; c++)
                    values[r * cols + c] = formula(r, c);
            return values;
        }

        protected static string[] Hints(string a, string b, string c)
        {
            return new[] { a, b, c };
        }

        protected static PuzzleStage Make(string title, string clue, PuzzleMode mode, int rows, int cols,
            int stateCount, int[] solution, int[] path, string[] hints, float reveal = 1.4f)
        {
            return new PuzzleStage
            {
                title = title,
                clue = clue,
                mode = mode,
                rows = rows,
                cols = cols,
                stateCount = Mathf.Max(2, stateCount),
                solution = solution ?? new int[0],
                path = path ?? new int[0],
                hintLevels = hints ?? Hints("Look again.", "Follow the strongest contrast.", "The answer is marked."),
                revealSeconds = reveal
            };
        }

        protected static PuzzleStage Sequence(string title, string clue, int rows, int cols, int[] solution, string[] hints)
        {
            return Make(title, clue, PuzzleMode.Sequence, rows, cols, 4, solution, null, hints);
        }

        protected static PuzzleStage Cycle(string title, string clue, int rows, int cols, int stateCount,
            Func<int, int, int> formula, string[] hints)
        {
            return Make(title, clue, PuzzleMode.CycleMatch, rows, cols, stateCount,
                Grid(rows, cols, formula), null, hints);
        }

        protected static PuzzleStage PathStage(string title, string clue, int rows, int cols, int[] path, string[] hints)
        {
            return Make(title, clue, PuzzleMode.Path, rows, cols, 4, path, path, hints);
        }

        protected static PuzzleStage Phase(string title, string clue, int rows, int cols, int stateCount,
            Func<int, int, int> formula, string[] hints)
        {
            return Make(title, clue, PuzzleMode.PhaseNetwork, rows, cols, stateCount,
                Grid(rows, cols, formula), null, hints);
        }

        protected static PuzzleStage Memory(string title, string clue, int rows, int cols, int[] solution,
            string[] hints, float reveal = 1.4f)
        {
            return Make(title, clue, PuzzleMode.Memory, rows, cols, 4, solution, null, hints, reveal);
        }

        protected static PuzzleStage Synthesis(string title, string clue, int rows, int cols, int[] solution, string[] hints)
        {
            return Make(title, clue, PuzzleMode.Synthesis, rows, cols, 4, solution, null, hints);
        }
    }
}
