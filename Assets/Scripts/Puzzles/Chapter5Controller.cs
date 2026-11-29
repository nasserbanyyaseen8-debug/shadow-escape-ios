namespace RootedEchoes.Puzzles
{
    /// <summary>Chapter 5 — the grand synthesis of all earlier mechanics.</summary>
    public sealed class Chapter5Controller : PuzzleChapterController
    {
        public override int ChapterIndex => 4;

        public override PuzzleStage[] Stages => WithGenerated(new[]
        {
            Sequence("First Light", "The sanctuary repeats the oldest echo before it will open.", 4, 4,
                new[] { 3, 2, 1, 0, 4, 8, 12 },
                Hints("The oldest echo walks left.", "Across the top row, then down the left column.",
                      "Trace 4, 3, 2, 1, 5, 9, 13.")),

            Cycle("Sanctum Dials", "Four dials hold the four earlier seasons in shifted order.", 4, 4, 4,
                (r, c) => (r + c * 3) % 4,
                Hints("Columns move three places at a time.", "Add three per column, then add the row.",
                      "Target rows: 0321 / 1032 / 2103 / 3210.")),

            Memory("Constellation", "Six stars appear briefly above the final gate.", 4, 4,
                new[] { 5, 10, 6, 9, 14, 11 },
                Hints("The constellation starts near the middle.", "Sixth, eleventh, seventh, tenth, fifteenth, twelfth.",
                      "Order: 6, 11, 7, 10, 15, 12."), 1.8f),

            PathStage("Final Rootway", "Every earlier path meets here. Follow the living network.", 5, 5,
                new[] { 0, 1, 2, 3, 8, 13, 18, 19, 20, 21, 22, 23, 24 },
                Hints("The route circles the canopy once.", "Across the top, down the right side, then across the bottom.",
                      "Route: 1, 2, 3, 4, 9, 14, 19, 20, 21, 22, 23, 24, 25.")),

            Phase("Temporal Heart", "The last heart turns itself, its right neighbour and its lower neighbour.", 4, 4, 4,
                (r, c) => (r + c) % 4,
                Hints("The heart uses four phases.", "Each touch advances right and down as well as the centre.",
                      "Final pattern rows: 0123 / 1230 / 2301 / 3012.")),

            Synthesis("Grand Synthesis", "Echo, tide, glyph, loom and memory become one final key.", 5, 5,
                new[] { 0, 6, 12, 18, 24, 19, 14, 9, 4, 3, 2, 7, 8, 13, 17, 22, 23 },
                Hints("The final key is a spiral with one short return.", "Down the diagonal, climb the next diagonal, then cross the base.",
                      "Trace 1, 7, 13, 19, 25, 20, 15, 10, 5, 4, 3, 8, 9, 14, 18, 23, 24."))
        });
    }
}
