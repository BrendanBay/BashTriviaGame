#!/usr/bin/env bash
###############################################################################
# trivia.sh - Bash Trivia Game
#
# Author:      Brendan Bay
# Description: A menu-driven trivia game written in Bash. Each round the
#              player is offered two random topics, picks one, and answers
#              three multiple-choice questions from that topic. Correct
#              answers earn points. Scores are saved to a high-score board,
#              and two players can go head-to-head on the same questions.
#              Players can also add their own categories and questions.
#
# Usage:       ./trivia.sh
#
# Files:       questions/<Category>.txt  - one question per line (see below)
#              highscores.txt            - saved scores (created automatically)
#
# Question file format (one question per line, fields separated by "|"):
#     Question text|Choice A|Choice B|Choice C|Choice D|Correct letter
#   Example:
#     What is 7 x 8?|54|56|64|48|B
#   Lines that are blank or start with "#" are ignored.
#
# Compatibility: Written to run on Bash 3.2+ (the default on macOS) as well
#                as modern Linux Bash, so it avoids Bash-4-only features
##############################################################################

#------------------------------------------------------------------------------
# Configuration / global constants
#------------------------------------------------------------------------------

# Folder the script lives in, so it works no matter where it is launched from.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
QUESTIONS_DIR="$SCRIPT_DIR/questions"   # where category files are stored
SCORE_FILE="$SCRIPT_DIR/highscores.txt" # where high scores are stored

POINTS_PER_CORRECT=10   # points awarded for each correct answer
QUESTIONS_PER_ROUND=3   # questions asked per round it can be changed to make a longer game
TOP_SCORES_SHOWN=10     # how many entries to show on the high-score board

# Global variables that functions use to "return" values. Bash functions can
# only return a numeric exit status, so results are passed back through these.
CATEGORIES=()        # list of category names (file names without .txt)
ROUND_QUESTIONS=()   # the questions chosen for the current round
SELECTED_CATEGORY="" # category the player picked
ROUND_CORRECT=0      # number of correct answers in the last round played

#------------------------------------------------------------------------------
# Utility functions
#------------------------------------------------------------------------------

# clear_screen: clears the terminal (silently does nothing if not a terminal).
clear_screen() {
    clear 2>/dev/null || true
}

# on_eof: called when input ends (e.g. the user presses Ctrl+D). Because some
# reads happen inside $(...) subshells, it signals the main script by PID ($$)
# so the whole game exits, not just the subshell.
on_eof() {
    echo >&2
    echo "Input closed. Goodbye!" >&2
    kill -TERM $$ 2>/dev/null
    exit 0
}
trap 'exit 0' TERM

# pause: waits for the user to press Enter before continuing.
pause() {
    echo
    read -r -p "Press Enter to continue..." _ || on_eof
}

# print_header <title>: prints a boxed title banner.
print_header() {
    echo "=================================================="
    printf "  %s\n" "$1"
    echo "=================================================="
}

# to_upper <text>: prints the text converted to UPPERCASE
to_upper() {
    echo "$1" | tr '[:lower:]' '[:upper:]'
}

# trim <text>: prints the text with leading/trailing whitespace removed.
trim() {
    local text="$1"
    text="${text#"${text%%[![:space:]]*}"}"   # strip leading spaces
    text="${text%"${text##*[![:space:]]}"}"   # strip trailing spaces
    echo "$text"
}

# display_name <category>: turns a file-style name into a readable one
# (underscores become spaces, e.g. "World_Capitals" -> "World Capitals").
display_name() {
    echo "${1//_/ }"
}

# read_nonempty <prompt> : keeps asking until the user types something that
# is not empty and does not contain "|" (which would break the file format).
# The answer is printed so it can be captured with $(...).
read_nonempty() {
    local prompt="$1" value
    while true; do
        read -r -p "$prompt" value || on_eof
        value="$(trim "$value")"
        if [[ -z "$value" ]]; then
            echo "  Input cannot be empty. Try again." >&2
        elif [[ "$value" == *"|"* ]]; then
            echo "  The '|' character is not allowed. Try again." >&2
        else
            echo "$value"
            return 0
        fi
    done
}

# read_menu_choice <prompt> <min> <max>: loops until the user enters a whole
# number between min and max, then prints it.
read_menu_choice() {
    local prompt="$1" min="$2" max="$3" choice
    while true; do
        read -r -p "$prompt" choice || on_eof
        choice="$(trim "$choice")"
        if [[ "$choice" =~ ^[0-9]+$ ]] && (( choice >= min && choice <= max )); then
            echo "$choice"
            return 0
        fi
        echo "  Please enter a number from $min to $max." >&2
    done
}

#------------------------------------------------------------------------------
# Category and question loading
#------------------------------------------------------------------------------

# load_categories: fills the CATEGORIES array with every category file found
# in the questions folder.
load_categories() {
    CATEGORIES=()
    local file
    for file in "$QUESTIONS_DIR"/*.txt; do
        [[ -e "$file" ]] || continue            # folder is empty
        local name
        name="$(basename "$file" .txt)"
        CATEGORIES+=("$name")
    done
}

# count_questions <category>: prints how many valid questions a category has.
count_questions() {
    local file="$QUESTIONS_DIR/$1.txt"
    # Count lines that are not blank and not comments.
    grep -v -e '^[[:space:]]*$' -e '^[[:space:]]*#' "$file" 2>/dev/null | wc -l | tr -d ' '
}

# playable_categories: prints (one per line) categories that have enough
# questions to play a full round.
playable_categories() {
    local cat
    for cat in "${CATEGORIES[@]}"; do
        if (( $(count_questions "$cat") >= QUESTIONS_PER_ROUND )); then
            echo "$cat"
        fi
    done
}

# choose_category: offers the player two random playable categories and
# stores their pick in SELECTED_CATEGORY. Returns 1 if fewer than two
# categories are playable.
choose_category() {
    load_categories

    local playable=() line
    while IFS= read -r line; do
        [[ -n "$line" ]] && playable+=("$line")
    done < <(playable_categories)

    local count=${#playable[@]}
    if (( count < 2 )); then
        echo "You need at least two categories with $QUESTIONS_PER_ROUND or more"
        echo "questions to play. Add some from the main menu."
        return 1
    fi

    # Pick two different random categories.
    local first=$(( RANDOM % count ))
    local second=$(( RANDOM % count ))
    while (( second == first )); do
        second=$(( RANDOM % count ))
    done
    local option1="${playable[$first]}"
    local option2="${playable[$second]}"

    echo "Choose your topic:"
    echo "  1) $(display_name "$option1")"
    echo "  2) $(display_name "$option2")"
    local pick
    pick="$(read_menu_choice "Enter 1 or 2: " 1 2)"

    if [[ "$pick" == "1" ]]; then
        SELECTED_CATEGORY="$option1"
    else
        SELECTED_CATEGORY="$option2"
    fi
    return 0
}

# pick_round_questions <category>: randomly chooses QUESTIONS_PER_ROUND
# different questions from the category and stores them in ROUND_QUESTIONS.
pick_round_questions() {
    local file="$QUESTIONS_DIR/$1.txt"
    local all=() line

    # Read every valid question line into the "all" array.
    while IFS= read -r line || [[ -n "$line" ]]; do
        [[ -z "$(trim "$line")" ]] && continue   # skip blank lines
        [[ "$line" =~ ^[[:space:]]*# ]] && continue   # skip comments
        all+=("$line")
    done < "$file"

    # Shuffles the array with the Fisher-Yates algorithm, then takes the first N.
    # Found this online very handy.
    local i j temp
    for (( i = ${#all[@]} - 1; i > 0; i-- )); do
        j=$(( RANDOM % (i + 1) ))
        temp="${all[$i]}"
        all[$i]="${all[$j]}"
        all[$j]="$temp"
    done

    ROUND_QUESTIONS=("${all[@]:0:$QUESTIONS_PER_ROUND}")
}

#------------------------------------------------------------------------------
# Gameplay
#------------------------------------------------------------------------------

# ask_question <question line> <question number>: shows one question, reads
# the player's answer (looping until it is A, B, C, or D), and gives feedback.
# Returns 0 if the answer was correct, 1 if it was wrong.
ask_question() {
    local line="$1" number="$2"
    local question a b c d correct

    # Split the line on "|" into its six fields.
    IFS='|' read -r question a b c d correct <<< "$line"
    correct="$(to_upper "$(trim "$correct")")"

    echo
    echo "Question $number of $QUESTIONS_PER_ROUND:"
    echo "  $question"
    echo "    A) $a"
    echo "    B) $b"
    echo "    C) $c"
    echo "    D) $d"

    local answer
    while true; do
        read -r -p "Your answer (A-D): " answer || on_eof
        answer="$(to_upper "$(trim "$answer")")"
        [[ "$answer" =~ ^[ABCD]$ ]] && break
        echo "  Please type A, B, C, or D."
    done

    if [[ "$answer" == "$correct" ]]; then
        echo "  Correct! +$POINTS_PER_CORRECT points"
        return 0
    fi

    # Look up the text of the correct answer to show the player.
    local correct_text
    case "$correct" in
        A) correct_text="$a" ;;
        B) correct_text="$b" ;;
        C) correct_text="$c" ;;
        D) correct_text="$d" ;;
    esac
    echo "  Wrong. The correct answer was $correct) $correct_text"
    return 1
}

# play_round <player name>: asks every question in ROUND_QUESTIONS and stores
# the number of correct answers in ROUND_CORRECT.
play_round() {
    local player="$1"
    ROUND_CORRECT=0

    echo
    echo "----- $player: $(display_name "$SELECTED_CATEGORY") -----"

    local i
    for (( i = 0; i < ${#ROUND_QUESTIONS[@]}; i++ )); do
        if ask_question "${ROUND_QUESTIONS[$i]}" $(( i + 1 )); then
            ROUND_CORRECT=$(( ROUND_CORRECT + 1 ))
        fi
    done

    local score=$(( ROUND_CORRECT * POINTS_PER_CORRECT ))
    echo
    echo "$player got $ROUND_CORRECT out of ${#ROUND_QUESTIONS[@]} correct for $score points."
}

# save_score <name> <correct> <total> <category>: appends a result to the
# high-score file. Format: name|score|correct|total|category|date
save_score() {
    local name="$1" correct="$2" total="$3" category="$4"
    local score=$(( correct * POINTS_PER_CORRECT ))
    local date
    date="$(date '+%Y-%m-%d')"
    echo "$name|$score|$correct|$total|$(display_name "$category")|$date" >> "$SCORE_FILE"
}

# single_player: runs one complete single-player game.
single_player() {
    clear_screen
    print_header "Single Player"
    local name
    name="$(read_nonempty "Enter your name: ")"
    echo

    choose_category || { pause; return; }
    pick_round_questions "$SELECTED_CATEGORY"
    play_round "$name"
    save_score "$name" "$ROUND_CORRECT" "${#ROUND_QUESTIONS[@]}" "$SELECTED_CATEGORY"
    echo "Your score has been saved to the high-score board."
    pause
}

# two_player: two players answer the SAME three questions, one after the
# other. Both scores are saved and the winner is announced.
two_player() {
    clear_screen
    print_header "Two Player - Head to Head"
    local p1 p2
    p1="$(read_nonempty "Player 1 name: ")"
    p2="$(read_nonempty "Player 2 name: ")"
    echo

    echo "$p1, you pick the topic."
    choose_category || { pause; return; }
    pick_round_questions "$SELECTED_CATEGORY"

    # Player 1's turn
    play_round "$p1"
    local p1_correct=$ROUND_CORRECT
    save_score "$p1" "$p1_correct" "${#ROUND_QUESTIONS[@]}" "$SELECTED_CATEGORY"
    echo
    clear_screen
    read -r -p "$p2, it's your turn. Press Enter when $p1 isn't looking..." _ || on_eof

    # Player 2's turn (same questions)
    print_header "Two Player - Head to Head"
    play_round "$p2"
    local p2_correct=$ROUND_CORRECT
    save_score "$p2" "$p2_correct" "${#ROUND_QUESTIONS[@]}" "$SELECTED_CATEGORY"

    # Final results
    echo
    print_header "Results"
    printf "  %-20s %d correct (%d pts)\n" "$p1" "$p1_correct" $(( p1_correct * POINTS_PER_CORRECT ))
    printf "  %-20s %d correct (%d pts)\n" "$p2" "$p2_correct" $(( p2_correct * POINTS_PER_CORRECT ))
    echo
    if (( p1_correct > p2_correct )); then
        echo "  $p1 wins!"
    elif (( p2_correct > p1_correct )); then
        echo "  $p2 wins!"
    else
        echo "  It's a tie!"
    fi
    pause
}

#------------------------------------------------------------------------------
# High scores
#------------------------------------------------------------------------------

# view_high_scores: shows the top scores, highest first.
view_high_scores() {
    clear_screen
    print_header "High Scores (Top $TOP_SCORES_SHOWN)"

    if [[ ! -s "$SCORE_FILE" ]]; then
        echo "No scores yet. Play a game to get on the board!"
        pause
        return
    fi

    printf "%-4s %-18s %-7s %-9s %-16s %s\n" "#" "Name" "Score" "Correct" "Category" "Date"
    echo "--------------------------------------------------------------------"

    # Sort by score (field 2) highest first, then by date; show the top N.
    local rank=1 name score correct total category date
    while IFS='|' read -r name score correct total category date; do
        printf "%-4s %-18s %-7s %-9s %-16s %s\n" \
            "$rank" "$name" "$score" "$correct/$total" "$category" "$date"
        rank=$(( rank + 1 ))
    done < <(sort -t'|' -k2,2nr -k6,6r "$SCORE_FILE" | head -n "$TOP_SCORES_SHOWN")

    pause
}

# reset_high_scores: deletes all saved scores after confirmation.
reset_high_scores() {
    local confirm
    read -r -p "Erase ALL high scores? (y/n): " confirm || on_eof
    if [[ "$(to_upper "$confirm")" == "Y" ]]; then
        : > "$SCORE_FILE"
        echo "High scores cleared."
    else
        echo "Cancelled."
    fi
    pause
}

#------------------------------------------------------------------------------
# Adding content
#------------------------------------------------------------------------------

# add_category: creates a new, empty category file, then offers to add
# questions to it right away.
add_category() {
    clear_screen
    print_header "Add a Category"

    local name
    while true; do
        name="$(read_nonempty "New category name: ")"
        # Only allow letters, numbers, and spaces so the file name is safe.
        if [[ ! "$name" =~ ^[A-Za-z0-9\ ]+$ ]]; then
            echo "  Use only letters, numbers, and spaces."
            continue
        fi
        name="${name// /_}"   # spaces -> underscores for the file name
        if [[ -e "$QUESTIONS_DIR/$name.txt" ]]; then
            echo "  That category already exists."
            continue
        fi
        break
    done

    {
        echo "# Category: $(display_name "$name")"
        echo "# Format: Question|Choice A|Choice B|Choice C|Choice D|Correct letter"
    } > "$QUESTIONS_DIR/$name.txt"

    echo "Category '$(display_name "$name")' created."
    echo "It needs at least $QUESTIONS_PER_ROUND questions before it can be played."

    local more
    read -r -p "Add questions to it now? (y/n): " more || on_eof
    if [[ "$(to_upper "$more")" == "Y" ]]; then
        add_questions_to "$name"
    else
        pause
    fi
}

# add_question: lets the player pick an existing category and add questions.
add_question() {
    clear_screen
    print_header "Add a Question"
    load_categories

    if (( ${#CATEGORIES[@]} == 0 )); then
        echo "There are no categories yet. Create one first."
        pause
        return
    fi

    echo "Which category?"
    local i
    for (( i = 0; i < ${#CATEGORIES[@]}; i++ )); do
        printf "  %d) %s (%s questions)\n" $(( i + 1 )) \
            "$(display_name "${CATEGORIES[$i]}")" "$(count_questions "${CATEGORIES[$i]}")"
    done

    local pick
    pick="$(read_menu_choice "Enter a number: " 1 ${#CATEGORIES[@]})"
    add_questions_to "${CATEGORIES[$(( pick - 1 ))]}"
}

# add_questions_to <category>: loop that keeps adding questions to the given
# category until the user says they are done.
add_questions_to() {
    local category="$1" file="$QUESTIONS_DIR/$1.txt"
    local question a b c d correct again

    while true; do
        echo
        echo "Adding a question to $(display_name "$category"):"
        question="$(read_nonempty "  Question: ")"
        a="$(read_nonempty "  Choice A: ")"
        b="$(read_nonempty "  Choice B: ")"
        c="$(read_nonempty "  Choice C: ")"
        d="$(read_nonempty "  Choice D: ")"

        while true; do
            read -r -p "  Correct letter (A-D): " correct || on_eof
            correct="$(to_upper "$(trim "$correct")")"
            [[ "$correct" =~ ^[ABCD]$ ]] && break
            echo "  Please type A, B, C, or D."
        done

        echo "$question|$a|$b|$c|$d|$correct" >> "$file"
        echo "  Saved! $(display_name "$category") now has $(count_questions "$category") questions."

        read -r -p "Add another question? (y/n): " again || on_eof
        [[ "$(to_upper "$again")" == "Y" ]] || break
    done
    pause
}

#------------------------------------------------------------------------------
# Main menu
#------------------------------------------------------------------------------

# main_menu: the program's main loop. Runs until the user chooses Quit.
main_menu() {
    local choice
    while true; do
        clear_screen
        print_header "BASH TRIVIA"
        echo "  1) Play (single player)"
        echo "  2) Play vs. a friend"
        echo "  3) View high scores"
        echo "  4) Add a question"
        echo "  5) Add a category"
        echo "  6) Reset high scores"
        echo "  7) Quit"
        echo
        choice="$(read_menu_choice "Choose an option: " 1 7)"

        case "$choice" in
            1) single_player ;;
            2) two_player ;;
            3) view_high_scores ;;
            4) add_question ;;
            5) add_category ;;
            6) reset_high_scores ;;
            7) echo "Thanks for playing!"; exit 0 ;;
        esac
    done
}

#------------------------------------------------------------------------------
# Program start
#------------------------------------------------------------------------------

mkdir -p "$QUESTIONS_DIR"   # make sure the questions folder exists
touch "$SCORE_FILE"         # make sure the score file exists
main_menu
