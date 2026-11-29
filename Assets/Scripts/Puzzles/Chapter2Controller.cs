namespace RootedEchoes.Puzzles
{
    /// <summary>Chapter 2 — resonance, currents and connected multi-state stones.</summary>
    public sealed class Chapter2Controller : PuzzleChapterController
    {
        public override int ChapterIndex => 1;

        public override PuzzleStage[] Stages => WithGenerated(new[]
        {
            Memory("Tidal Recall", "The tide flashes a melody. Hold it, then ring the stones again.", 3, 3,
                new[] { 4, 0, 8, 2 },
                Hints("Watch the centre first.", "Centre, top-left, bottom-right, top-right.",
                      "Order: 5, 1, 9, 3."), 1.7f),

            Cycle("Water Locks", "Each sluice rests in one of four positions.", 3, 3, 4,
                (r, c) => (r + c * 2) % 4,
                Hints("Columns matter more than rows here.", "Double the column, add the row, then wrap at four.",
                      "Target rows: 0242 / 1313 / 2420.")),

            PathStage("Current Thread", "Guide the current from the spring to the basin.", 4, 4,
                new[] { 0, 4, 5, 9, 13, 14, 15 },
                Hints("The water prefers shadows on the left first.", "Down, right, down, down, right, right.",
                      "Route: 1, 5, 6, 10, 14, 15, 16.")),

            Phase("Harmonic Stones", "Touching a stone also turns the stones linked beside and below it.", 3, 3, 3,
                (r, c) => (r * 2 + c + 1) % 3,
                Hints("A tap is never solitary.", "Each tap advances its own stone, the one to its right and the one below.",
                      "Final pattern rows: 120 / 012 / 201.")),

            Sequence("Long Resonance", "Six stones must answer in the order the tide whispers.", 4, 4,
                new[] { 3, 7, 6, 10, 14, 15 },
                Hints("Start at the right edge of the first row.", "Right edge, down, left, down-right, down, right.",
                      "Trace 4, 8, 7, 11, 15, 16.")),

            Synthesis("Shifting Sanctum", "Recall, current and harmony combine in one long tide.", 4, 4,
                new[] { 1, 2, 6, 5, 9, 13, 14, 10, 11 },
                Hints("The tide walks a small square, then descends.", "Right, right, down-left, then down twice and climb.",
                      "Trace 2, 3, 7, 6, 10, 14, 15, 11, 12."))
        });
    }
}
