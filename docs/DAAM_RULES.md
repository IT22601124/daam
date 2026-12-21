# Sri Lankan Daam (දාම්) — Authoritative Rules Specification

This document records the confirmed rules implemented by the **Daam** game engine (`lib/models/game_rules.dart`).

---

## 1. Board Layout & Starting Setup

- **Grid:** **12 × 12** checkered board (144 total squares).
- **Playable squares:** The **72 white (light) spaces** (`(row + col) % 2 == 0` when top-left is white and bottom-left is dark).
- **Pieces:** **30 pieces per player**, placed on the white spaces in the **first 5 ranks** on each player's side:
  - Computer (Dark) occupies the white spaces of rows `0..4`.
  - Human (Light / Crimson) occupies the white spaces of rows `7..11`.
  - Rows `5..6` begin empty.
- **First turn:** Human moves first.

---

## 2. Regular Piece Movement & Captures

- **Quiet Movement:** Regular pieces move **1 square diagonally forward** onto an adjacent unoccupied white space (they cannot move backward).
- **Captures:** Opponent pieces are captured by hopping diagonally (forward or backward) over an adjacent enemy piece into the immediately empty white space beyond it.
- **Multiple Hops:** Multiple hops by one piece are **allowed** in one turn if possible (a player may make a single hop or chain further hops in the same turn).
- **Optional Captures (Configurable):** By default, capturing is optional so players may freely choose any legal move or capture. A **Mandatory Capture** toggle remains available in Settings for regional variations.

---

## 3. King (*Dama*) Promotion, Movement & Captures

- **Promotion:** When a regular piece reaches the opposite edge of the board from where it started (row `0` for Human, row `11` for Computer), it becomes a **King (*Dama*)**.
- **King Quiet Movement:** A King may move diagonally **any number of empty spaces** in any of the 4 diagonal directions. It cannot hop over friendly pieces, nor hop over opponent pieces except to capture them.
- **King Captures:** A King may capture an opponent piece proceeding along its diagonal in one direction as long as the next space beyond the piece to be captured is empty (and may land on any consecutive empty space beyond it before the next obstacle).
- **King Multiple Captures (Same Diagonal + Edge Rebound):**
  - Multiple captures for a King can **only be made along the same diagonal** (continuing in the same direction).
  - **Exception:** When a capture brings the King to an **edge of the board** (row `0`, row `11`, column `0`, or column `11`), it may continue capturing along the **next available (reflected) diagonal**, if possible.

---

## 4. Winning & Draw Conditions

- **Win:** The player who captures **all of the opponent's pieces** (or leaves the opponent with no legal moves) wins.
- **Draw Protection:** Threefold position repetition or 40 consecutive king-only moves without a capture ends the match in a draw to prevent infinite loops.
