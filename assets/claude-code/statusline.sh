#!/usr/bin/env bash
# Claude Code status line — model settings, context window, session cost, usage limits.
#
# Payload schema verified against Claude Code 2.1.207:
#   .model.{id,display_name}          .effort.level        .thinking.enabled
#   .fast_mode                        .output_style.name
#   .context_window.{total_input_tokens,context_window_size,used_percentage}
#   .cost.{total_cost_usd,total_duration_ms,total_lines_added,total_lines_removed}
#   .rate_limits.{five_hour,seven_day}.{used_percentage,resets_at}
#     used_percentage is 0-100; resets_at is UNIX epoch SECONDS (not ISO).
#   rate_limits is absent entirely on API-key/console auth.
#
# Requires: jq.
#
# ICONS: this terminal's font covers only the Nerd Font Material Design block
# (U+F0001-U+F1AF0). The legacy Font Awesome block (U+F000-U+F2E0) renders as
# tofu — do not use nf-fa-* glyphs here.
#
# Do NOT trust MDI *names* to tell you what a codepoint draws — they have been
# wrong repeatedly (F046E is a sprinting figure, not a rocket; F04C7 is the
# Spotify logo). Descriptions below are what each glyph VISIBLY DEPICTS, checked
# by eye in the real terminal. Verify any swap the same way.
#
#   󱐋 F140B  lightning bolt      -> effort level
#   󱓞 F14DE  rocket blasting off -> fast mode
#   󰍛 F035B  chip (CPU-ish)      -> context window
#   󰄔 F0114  cash / banknote     -> session cost
#   󰅐 F0150  clock               -> session duration
#   󰓅 F04C5  speedometer         -> burn rate ($/h)
#   󰑐 F0450  circular arrow      -> rate-limit reset countdown
#   󰏘 F03D8  palette             -> non-default output style
#   󰒲 F04B2  zzz / sleep         -> thinking disabled (the model is napping)
#   ✻ 273B   asterisk (plain Unicode, not Nerd) -> Claude mark, model name

RESET=$'\033[0m'; BOLD=$'\033[1m'; DIM=$'\033[2m'
GREY=$'\033[38;5;244m'; FAINT=$'\033[38;5;240m'; SILVER=$'\033[38;5;250m'
PINK=$'\033[38;5;212m'; CYAN=$'\033[38;5;80m'
GREEN=$'\033[38;5;114m'; YELLOW=$'\033[38;5;221m'; RED=$'\033[38;5;203m'
BLUE=$'\033[38;5;111m'; VIOLET=$'\033[38;5;141m'
SEP="${FAINT} · ${RESET}"

# Color ramp. Args: pct, warn, crit.
heat() {
  [ -z "$1" ] && { printf '%s' "$GREY"; return; }
  local p=${1%.*} warn=${2:-70} crit=${3:-90}
  if   [ "$p" -ge "$crit" ]; then printf '%s' "$RED"
  elif [ "$p" -ge "$warn" ]; then printf '%s' "$YELLOW"
  else printf '%s' "$GREEN"; fi
}

# Gradient bar. Args: pct, width, warn, crit.
bar() {
  local p=${1%.*} w=${2:-10} c fill i out=""
  [ -z "$p" ] && p=0
  [ "$p" -lt 0 ] && p=0
  [ "$p" -gt 100 ] && p=100
  c=$(heat "$p" "${3:-70}" "${4:-90}")
  fill=$(( (p * w + 50) / 100 ))
  out="$c"
  for ((i = 0; i < fill; i++)); do out+="━"; done
  out+="$FAINT"
  for ((i = fill; i < w; i++)); do out+="━"; done
  printf '%s%s' "$out" "$RESET"
}

fmt_tokens() {
  local n=${1%.*}
  [ -z "$n" ] && { printf '?'; return; }
  if [ "$n" -ge 1000000 ]; then
    local w=$((n / 1000000)) f=$(((n % 1000000) / 100000))
    if [ "$f" -eq 0 ]; then printf '%dM' "$w"; else printf '%d.%dM' "$w" "$f"; fi
  elif [ "$n" -ge 1000 ]; then printf '%dk' "$(((n + 500) / 1000))"
  else printf '%d' "$n"; fi
}

# Compact duration from seconds.
fmt_eta() {
  local s=${1%.*}
  [ -z "$s" ] && { printf '?'; return; }
  [ "$s" -le 0 ] && { printf 'now'; return; }
  [ "$s" -lt 60 ] && { printf '%ds' "$s"; return; }
  local m=$((s / 60)) h d
  [ "$m" -lt 60 ] && { printf '%dm' "$m"; return; }
  h=$((m / 60)); m=$((m % 60))
  if [ "$h" -lt 24 ]; then
    if [ "$m" -eq 0 ]; then printf '%dh' "$h"; else printf '%dh%02dm' "$h" "$m"; fi
    return
  fi
  d=$((h / 24)); h=$((h % 24))
  if [ "$h" -eq 0 ]; then printf '%dd' "$d"; else printf '%dd%dh' "$d" "$h"; fi
}

# A rate-limit segment: label, bar, pct, reset ETA.
limit() {
  local label=$1 pct=$2 resets=$3 seg
  if [ -z "$pct" ]; then return; fi
  seg="${GREY}${label}${RESET} $(bar "$pct" 8) $(heat "$pct")${BOLD}${pct%.*}%${RESET}"
  if [ -n "$resets" ] && [ "$resets" != "null" ]; then
    # Space after the glyph — Nerd Font icons render double-width in many
    # terminals and would otherwise collide with the digit that follows.
    seg="${seg} ${FAINT}󰑐 $(fmt_eta $(( ${resets%.*} - NOW )))${RESET}"
  fi
  printf '%s' "$seg"
}

NOW=$(date +%s 2>/dev/null || printf 0)
input=$(cat)

if ! command -v jq >/dev/null 2>&1; then
  printf '%s' "${PINK}Claude${RESET}${SEP}${RED}statusline: jq not found${RESET}"
  exit 0
fi

# One field per line, read with mapfile: tab is an IFS *whitespace* char, so
# `read` would collapse runs of tabs and shift every field after an empty one.
mapfile -t F < <(
  printf '%s' "$input" | jq -r '
    (.model.display_name // "Claude"),
    (.effort.level // ""),
    ((.thinking.enabled == false) | tostring),
    (.fast_mode // false | tostring),
    (.output_style.name // ""),
    (.context_window.total_input_tokens // ""),
    (.context_window.context_window_size // ""),
    (.context_window.used_percentage // ""),
    (.cost.total_cost_usd // 0),
    (.cost.total_duration_ms // 0),
    (.cost.total_lines_added // 0),
    (.cost.total_lines_removed // 0),
    (.rate_limits.five_hour.used_percentage // ""),
    (.rate_limits.five_hour.resets_at // ""),
    (.rate_limits.seven_day.used_percentage // ""),
    (.rate_limits.seven_day.resets_at // "")
  ' 2>/dev/null
)

model=${F[0]:-Claude} effort=${F[1]}  nothink=${F[2]}  fast=${F[3]}
style=${F[4]}         used=${F[5]}    size=${F[6]}     ctxpct=${F[7]}
cost=${F[8]:-0}       dur=${F[9]:-0}  added=${F[10]:-0} removed=${F[11]:-0}
f5p=${F[12]}          f5r=${F[13]}    s7p=${F[14]}     s7r=${F[15]}

# ---- Line 1: model settings + context window --------------------------------
# display_name carries the variant in parens ("Opus 4.8 (1M context)"); the
# window size is shown separately, so drop it.
name=${model% (*}
line1="${BOLD}${PINK}✻ ${name}${RESET}"

[ -n "$effort" ] && line1="${line1}${SEP}${VIOLET}󱐋 ${effort}${RESET}"
[ "$fast" = "true" ] && line1="${line1}${SEP}${YELLOW}󱓞 fast${RESET}"
# Thinking is on by default everywhere, so it's only worth surfacing when
# explicitly OFF — an absent key must not read as disabled.
[ "$nothink" = "true" ] && line1="${line1}${SEP}${FAINT}󰒲 no-think${RESET}"
[ -n "$style" ] && [ "$style" != "default" ] && line1="${line1}${SEP}${GREY}󰏘 ${style}${RESET}"

if [ -n "$ctxpct" ]; then
  # Context pressure matters earlier than rate limits — warn at 60, crit at 80.
  line1="${line1}${SEP}${GREY}󰍛${RESET} $(bar "$ctxpct" 10 60 80) $(fmt_tokens "$used")${FAINT}/$(fmt_tokens "$size")${RESET} $(heat "$ctxpct" 60 80)${BOLD}${ctxpct%.*}%${RESET}"
fi

# ---- Line 2: session cost + usage limits ------------------------------------
line2="${BOLD}${BLUE}󰄔 \$$(printf '%.2f' "${cost:-0}")${RESET}"

secs=$(( ${dur%.*} / 1000 ))
if [ "$secs" -gt 0 ]; then
  line2="${line2} ${SILVER}󰅐 $(fmt_eta "$secs")${RESET}"
  # Burn rate is meaningless on a session that has barely started (a $0.30 first
  # turn over 20s extrapolates to $54/h), so hold it back for the first 2 min.
  if [ "$secs" -ge 120 ]; then
    rate=$(awk -v c="${cost:-0}" -v s="$secs" 'BEGIN {
      r = c / (s / 3600)
      printf (r >= 10 ? "%.0f" : "%.1f"), r
    }' 2>/dev/null)
    [ -n "$rate" ] && line2="${line2} ${SILVER}󰓅 \$${rate}/h${RESET}"
  fi
fi

if [ "${added:-0}" -gt 0 ] || [ "${removed:-0}" -gt 0 ]; then
  line2="${line2} ${GREEN}+${added}${RESET}${FAINT}/${RESET}${RED}-${removed}${RESET}"
fi

five=$(limit "5h" "$f5p" "$f5r")
seven=$(limit "7d" "$s7p" "$s7r")
[ -n "$five" ] && line2="${line2}${SEP}${five}"
[ -n "$seven" ] && line2="${line2}${SEP}${seven}"
# No rate_limits block at all => API-key auth, which has no subscription limits.
[ -z "$five$seven" ] && line2="${line2}${SEP}${FAINT}no plan limits${RESET}"

printf '%s\n%s' "$line1" "$line2"
