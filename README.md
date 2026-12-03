# Bash Trivia — User Guide

**Author:** Brendan Bay

Bash Trivia is a trivia game you play in the terminal. Each round you pick one of two topics, then answer three multiple-choice questions. Every correct answer is worth **10 points**. You can play alone, challenge a friend head-to-head, check the high-score board, and add your own questions and categories.

---

## 1. Requirements

- A computer running **Linux** or **macOS**. On Windows, use **WSL** or **Git Bash**.
- **Bash 3.2 or newer**, which comes with all of the systems above. To check your version, run `bash --version`.

## 2. Setup

1. Put the `bash-trivia` folder anywhere on your computer.
2. Open a terminal and go into that folder:
   ```bash
   cd path/to/bash-trivia
   ```
3. Make the script runnable. You only have to do this once:
   ```bash
   chmod +x trivia.sh
   ```

## 3. Starting the game

```bash
./trivia.sh
```

The main menu appears:

```
==================================================
  BASH TRIVIA
==================================================
  1) Play (single player)
  2) Play vs. a friend
  3) View high scores
  4) Add a question
  5) Add a category
  6) Reset high scores
  7) Quit
```

To choose an option, type its number and press **Enter**.

---

## 4. Playing

### Single player (option 1)
1. Enter your name.
2. Two random topics appear. Type **1** or **2** to choose one.
3. Answer the three questions by typing **A**, **B**, **C**, or **D**. Lowercase works too.
4. After each answer you see whether you were right. If you were wrong, the game shows the correct answer.
5. At the end you see your total, and your score goes on the high-score board automatically.

```
Question 1 of 3:
  What is the capital of Oklahoma?
    A) Tulsa
    B) Norman
    C) Oklahoma City
    D) Lawton
Your answer (A-D): c
  Correct! +10 points
```

### Play vs. a friend (option 2)
1. Each player enters a name.
2. Player 1 chooses the topic.
3. Player 1 answers the three questions.
4. Player 2 gets the **same three questions**. Before Player 2 starts, the screen clears so they can't see Player 1's answers. Press Enter when Player 1 isn't looking.
5. The results screen shows both scores and names the winner, or calls a tie. Both scores are saved to the high-score board.

### Scoring

| Correct answers | Points |
|---|---|
| 3 / 3 | 30 |
| 2 / 3 | 20 |
| 1 / 3 | 10 |
| 0 / 3 | 0 |

---

## 5. High scores (option 3)

This screen shows the **top 10 scores** of all time, highest first, with each player's name, score, number correct, category, and date.

**Reset high scores (option 6)** erases the whole board. The game asks you to confirm with `y` first.

---

## 6. Adding your own content

### Add a category (option 5)
1. Type a name for the category, such as `World Capitals`. Use only letters, numbers, and spaces.
2. Choose `y` to start adding questions right away.

> A category needs at least **3 questions** before it appears as a topic choice. The game also needs at least **two** playable categories.

### Add a question (option 4)
1. Pick a category from the list. The list shows how many questions each category already has.
2. Type the question, then choices A–D, then the letter of the correct answer.
3. Choose `y` to add another question or `n` to finish.

```
Adding a question to World Capitals:
  Question: What is the capital of Japan?
  Choice A: Seoul
  Choice B: Tokyo
  Choice C: Beijing
  Choice D: Osaka
  Correct letter (A-D): B
  Saved! World Capitals now has 3 questions.
```

> You can't use the `|` character in questions or answers, because the game uses it to separate the fields in its files.

### Editing question files directly (advanced)
Every category is a text file in the `questions/` folder. Each line holds one question in this format:

```
Question|Choice A|Choice B|Choice C|Choice D|Correct letter
```

The game ignores lines that start with `#` and blank lines. The file name becomes the category name, and underscores show as spaces, so `World_Capitals.txt` appears as "World Capitals".

---

## 7. Quitting
Choose **7) Quit**, or press **Ctrl+C** at any time.

## 8. Troubleshooting

| Problem | Fix |
|---|---|
| `Permission denied` | Run `chmod +x trivia.sh`, or start the game with `bash trivia.sh`. |
| "You need at least two categories…" | Add questions until at least two categories have 3 or more. |
| A category never shows up as a choice | It has fewer than 3 questions. Add more with option 4. |
| A question shows blank choices | That line in the question file is missing a `|`-separated field. Fix it in a text editor. |
| You want to start the scores over | Use option 6, or delete `highscores.txt`. |

## 9. Files

```
bash-trivia/
├── trivia.sh          # the game
├── README.md          # this user guide
├── DOCUMENTATION.md   # technical/code documentation
├── highscores.txt     # created automatically when you first run the game
└── questions/
    ├── Geography.txt
    ├── History.txt
    ├── Math.txt
    ├── Physics.txt
    └── Sports.txt
```
