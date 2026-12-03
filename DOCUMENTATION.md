# Bash Trivia — Code Documentation

**Author:** Brendan Bay
**Language:** Bash (compatible with Bash 3.2+)
**Main file:** `trivia.sh`

This document explains how the program is organized: what each function does, how the data is stored, and how user input and loops drive the game. To learn how to play, see `README.md`.

---

## 1. Overview

`trivia.sh` is a menu-driven program. When it starts, it makes sure its data folder and score file exist, then enters `main_menu`, a `while true` loop that runs until the user chooses Quit. Each menu option calls one function, and that function returns to the menu when it finishes.

```
Program start
  └─ main_menu (loop)
       ├─ 1 → single_player ─┐
       ├─ 2 → two_player ────┼─ choose_category → pick_round_questions → play_round → ask_question (×3) → save_score
       ├─ 3 → view_high_scores
       ├─ 4 → add_question → add_questions_to (loop)
       ├─ 5 → add_category → add_questions_to (optional)
       ├─ 6 → reset_high_scores
       └─ 7 → exit
```

## 2. Requirements covered by the assignment

| Requirement | How it is met |
|---|---|
| User input | `read -r -p` prompts for names, menu choices, topic choice, answers, and new questions. Every input is validated. |
| Loops | The main menu loop, input-validation loops, the question loop in `play_round`, the Fisher-Yates shuffle loop, the category-loading loops, and the add-questions loop. |
| User picks one of two topics | `choose_category` randomly selects two playable categories and asks the user to pick 1 or 2. |
| Three questions per category | `pick_round_questions` picks `QUESTIONS_PER_ROUND` (3) distinct random questions. |
| Scoring system | Each correct answer adds `POINTS_PER_CORRECT` (10) points. |
| Users can add questions and categories | `add_question`, `add_category`, and `add_questions_to`. |
| High scores between a person and a friend | `two_player` gives both players the same questions and announces a winner. `save_score` and `view_high_scores` keep a sorted leaderboard. |

## 3. Data files

### 3.1 Question files: `questions/<Category>.txt`
Each category has its own plain-text file, and each line holds one question:

```
Question|Choice A|Choice B|Choice C|Choice D|Correct letter
```

- `|` separates the fields. It was chosen as the delimiter because questions rarely contain it.
- Blank lines and lines that start with `#` (comments) are skipped.
- The file name, without `.txt`, is the category's internal name. Underscores in the name are shown as spaces in the game.

### 3.2 Score file: `highscores.txt`
The game adds one line to this file for every finished round:

```
name|score|correct|total|category|date
Brendan|20|2|3|Physics|2026-12-01
```

`view_high_scores` sorts it with `sort -t'|' -k2,2nr -k6,6r`: by score from highest to lowest, then by newest date. It shows the top `TOP_SCORES_SHOWN` entries.

## 4. Configuration constants

These are defined at the top of the script. Change them to adjust the game.

| Variable | Default | Purpose |
|---|---|---|
| `QUESTIONS_DIR` | `<script dir>/questions` | Folder for the category files |
| `SCORE_FILE` | `<script dir>/highscores.txt` | High-score storage |
| `POINTS_PER_CORRECT` | `10` | Points for each correct answer |
| `QUESTIONS_PER_ROUND` | `3` | Questions per round, and the minimum questions a category needs to be playable |
| `TOP_SCORES_SHOWN` | `10` | Number of rows on the leaderboard |

`SCRIPT_DIR` is calculated from `${BASH_SOURCE[0]}`, so the game finds its files no matter which folder you launch it from.

## 5. Returning values from functions

A Bash function can only return a numeric exit status (0–255). The script passes results back in two ways:

1. **Global variables.** For example, `choose_category` sets `SELECTED_CATEGORY`, `pick_round_questions` sets the `ROUND_QUESTIONS` array, and `play_round` sets `ROUND_CORRECT`.
2. **Printing the result and capturing it with `$(...)`.** For example: `name="$(read_nonempty "Enter your name: ")"`. When a function is used this way, it prints its error messages to **stderr** (`>&2`) so they appear on screen instead of being captured into the variable.

Exit status is also used directly. `ask_question` returns `0` for a correct answer and `1` for a wrong one, so the caller can write `if ask_question ...; then`.

## 6. Function reference

### Utilities
| Function | Description |
|---|---|
| `clear_screen` | Clears the terminal. If no terminal is attached, it does nothing and doesn't fail. |
| `on_eof` | Runs when input ends (Ctrl+D or piped input runs out). It signals the main process with `kill -TERM $$`, so the whole game exits even when the read happened inside a `$(...)` subshell. A `trap 'exit 0' TERM` makes that exit clean. Without this, the validation loops would spin forever on EOF. |
| `pause` | Waits for the user to press Enter. |
| `print_header <title>` | Prints a banner. |
| `to_upper <text>` | Converts text to uppercase with `tr`. This works on Bash 3.2, where `${var^^}` doesn't exist. |
| `trim <text>` | Removes leading and trailing whitespace using parameter expansion. |
| `display_name <name>` | Converts underscores to spaces for display. |
| `read_nonempty <prompt>` | Loops until the input is not empty and contains no `\|`, then prints the input. |
| `read_menu_choice <prompt> <min> <max>` | Loops until the input is a whole number in the range, using the regex `^[0-9]+$` and an arithmetic check, then prints it. |

### Loading data
| Function | Description |
|---|---|
| `load_categories` | Loops over `questions/*.txt` and fills the `CATEGORIES` array. The `[[ -e ]]` check handles a folder with no files. |
| `count_questions <cat>` | Counts valid questions with `grep -v`, which excludes blank lines and comments, piped to `wc -l`. |
| `playable_categories` | Prints the categories that have at least `QUESTIONS_PER_ROUND` questions. |
| `choose_category` | Builds the list of playable categories, picks two different random indexes with `$RANDOM` (re-rolling until they differ), shows them, and stores the user's pick in `SELECTED_CATEGORY`. Returns `1` if fewer than two categories are playable. |
| `pick_round_questions <cat>` | Reads the valid lines into an array, shuffles the array with the **Fisher-Yates** algorithm, and takes the first N with array slicing (`${all[@]:0:N}`). This guarantees no question repeats within a round. |

### Gameplay
| Function | Description |
|---|---|
| `ask_question <line> <n>` | Splits the line with `IFS='\|' read -r ...`, shows the question and its choices, and loops until the answer matches `^[ABCD]$`. It compares the answer with the correct letter, prints feedback (including the correct answer's text when the player is wrong, found with `case`), and returns 0 or 1. |
| `play_round <player>` | A `for` loop over `ROUND_QUESTIONS` that calls `ask_question` and counts correct answers in `ROUND_CORRECT`. Prints the round summary. |
| `save_score <name> <correct> <total> <cat>` | Calculates the score and adds a line to `highscores.txt`. |
| `single_player` | Name → category → questions → play → save. |
| `two_player` | Gets two names. Player 1 picks the topic and plays, and that score is saved. The screen clears, then Player 2 plays the **same** `ROUND_QUESTIONS`, and that score is saved. The function compares the two `ROUND_CORRECT` values to name the winner or declare a tie. |

### High scores
| Function | Description |
|---|---|
| `view_high_scores` | Sorts the score file, keeps the top N with `head`, and loops over the result with `while IFS='\|' read` to print aligned columns with `printf`. If the file is empty (`-s` test), it shows a message instead. |
| `reset_high_scores` | Asks for `y/n` confirmation, then empties the file with `: > file`. |

### Adding content
| Function | Description |
|---|---|
| `add_category` | Loops until the name is valid (letters, numbers, and spaces only, and not already in use). Converts spaces to underscores and creates the file with header comments. Optionally continues into `add_questions_to`. |
| `add_question` | Lists the categories with their question counts, lets the user pick one, and calls `add_questions_to`. |
| `add_questions_to <cat>` | A loop that collects a question, four choices, and a correct letter (each validated), adds them to the file as one line, and repeats while the user answers `y`. |

### Main
| Function | Description |
|---|---|
| `main_menu` | The program's main `while true` loop. It shows the menu, reads a validated choice from 1 to 7, and sends it to the matching function with `case`. |

## 7. Input validation summary

| Input | Rule | Enforced by |
|---|---|---|
| Menu choice, topic choice, category number | Whole number within range | `read_menu_choice` |
| Names, questions, choices | Not empty, no `\|` | `read_nonempty` |
| Answer or correct letter | A–D, any case | regex loop in `ask_question` and `add_questions_to` |
| Category name | Letters, numbers, and spaces; must be unique | regex and file-exists check in `add_category` |
| Yes/no prompts | Only `y` or `Y` counts as yes | `to_upper` comparison |

## 8. Portability notes
- Arrays are filled with `while read` loops
- Random numbers come from Bash's built-in `$RANDOM`
- The script passes `shellcheck` with no warnings.

## 9. Testing performed
- Single player, including rejected invalid menu input (`9`) and an invalid answer (`z`).
- Two-player mode, checking that the winner is chosen correctly.
- Adding a category, including rejection of `|` in input and of an invalid correct letter (`e`).
- Adding a question to an existing category, and checking that a category becomes playable once it reaches 3 questions.
- Viewing the high-score board, checking the sort order.
- Resetting the high scores, and the "no scores yet" message.
- End of input (EOF): the game exits cleanly instead of looping forever.

## 10. Possible future improvements
- A timer for each question, using `read -t`.
- Difficulty levels that award different points.
- A separate leaderboard for each category.
- Mixing questions from several categories into one round.
