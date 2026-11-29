namespace RootedEchoes.Puzzles
{
    /// <summary>Chapter 3 — symbol deduction, light/shadow alignment and multi-part locks.</summary>
    public sealed class Chapter3Controller : PuzzleChapterController
    {
        public override int ChapterIndex => 2;

        public override PuzzleStage[] Stages => WithGenerated(new[]
        {
            Sequence("Twilight Marks", "Read the emblems from the darkest corner toward the light.", 3, 3,
                new[] { 8, 4, 0, 1, 5 },
                Hints("Twilight begins low and right.", "Bottom-right, centre, top-left, then down one and right one.",
                      "Trace 9, 5, 1, 2, 6.")),

            Cycle("Astral Dial", "Four glyph positions hold a repeating but shifted answer.", 3, 3, 4,
                (r, c) => (r * 3 + c + 2) % 4,
                Hints("The dial shifts by three each row.", "Triple the row, add the column, add two, then wrap.",
                      "Target rows: 230 / 123 / 012.")),

            PathStage("Shadow Seam", "Walk only where twilight touches the seam.", 4, 4,
                new[] { 3, 2, 1, 5, 9, 10, 14, 15 },
                Hints("Begin on the right of the top row.", "Go left twice, drop once, drop twice, then right, drop, right.",
                      "Route: 4, 3, 2, 6, 10, 11, 15, 16.")),

            Phase("Mirror Lattice", "Each alignment turns the stone and its right and lower neighbours.", 4, 4, 4,
                (r, c) => (r + c) % 4,
                Hints("Light travels right and down from every touch.", "A tap advances this node, its right neighbour and its lower neighbour.",
                      "Final pattern rows: 0123 / 1230 / 2301 / 3012.")),

            Memory("Glyph Recall", "Twilight shows a short constellation. Remember its order.", 3, 4,
                new[] { 2, 7, 4, 9, 10 },
                Hints("The constellation starts in the top row.", "Third, eighth, fifth, tenth, eleventh.",
                      "Order: 3, 8, 5, 10, 11."), 1.6f),

            Synthesis("Twilight Lock", "Mark, dial, seam and recall become one long key.", 4, 4,
                new[] { 15, 11, 7, 6, 2, 1, 5, 9, 13, 14, 10 },
                Hints("The key rises, crosses, then returns.", "Start bottom-right, climb, cross left, then descend and finish inward.",
                      "Trace 16, 12, 8, 7, 3, 2, 6, 10, 14, 15, 11."))
        });
    }
}
