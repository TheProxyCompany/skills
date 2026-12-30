#!/usr/bin/env bash
# Automated 10-check QA gate and contact-sheet exporter for video-explainer.
# Usage: qa-check.sh <project_dir> [video.mp4] [--aspect 16:9|9:16|1:1] [--max-duration 120] [--unvoiced] [--no-captions]
# Writes <project_dir>/work/qa/report.md, contact.jpg, and opening.jpg.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: qa-check.sh <project_dir> [video.mp4] [options]

Options:
  --aspect <16:9|9:16|1:1>   Expected aspect ratio (default: inferred from HTML or 16:9)
  --max-duration <seconds>   Maximum allowed runtime before +2s grace (default: 120)
  --unvoiced                 Skip speech loudness range check (silent or sparse SFX only)
  --no-captions              Skip caption-zone check in hyperframes check
  -h, --help                 Show this help message
EOF
}

die() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

PROJECT=""
VIDEO=""
ASPECT=""
MAX_DURATION="120"
UNVOICED="0"
CAPTIONS_ON="1"

while [ $# -gt 0 ]; do
  case "$1" in
    --aspect)
      [ $# -ge 2 ] || die "--aspect requires a value"
      ASPECT="$2"
      shift 2
      ;;
    --max-duration)
      [ $# -ge 2 ] || die "--max-duration requires a value"
      MAX_DURATION="$2"
      shift 2
      ;;
    --unvoiced)
      UNVOICED="1"
      shift
      ;;
    --no-captions)
      CAPTIONS_ON="0"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    -*)
      die "unknown option: $1"
      ;;
    *)
      if [ -z "$PROJECT" ]; then
        PROJECT="$1"
      elif [ -z "$VIDEO" ]; then
        VIDEO="$1"
      else
        die "unexpected argument: $1"
      fi
      shift
      ;;
  esac
done

[ -n "$PROJECT" ] || { usage; exit 1; }
[ -d "$PROJECT" ] || die "project directory not found: $PROJECT"
PROJECT="$(cd "$PROJECT" && pwd)"

if [ -z "$VIDEO" ]; then
  VIDEO="$(ls -t "$PROJECT"/renders/*.mp4 2>/dev/null | head -n 1 || true)"
  [ -n "$VIDEO" ] || die "no .mp4 found in $PROJECT/renders/ (pass video path explicitly)"
fi
[ -f "$VIDEO" ] || die "video file not found: $VIDEO"

HF_DIR="$PROJECT"
if [ ! -f "$HF_DIR/index.html" ] && [ -f "$PROJECT/hf/index.html" ]; then
  HF_DIR="$PROJECT/hf"
fi

if [ -z "$ASPECT" ] && [ -f "$HF_DIR/index.html" ]; then
  if grep -q 'data-width="1080".*data-height="1920"' "$HF_DIR/index.html" 2>/dev/null; then
    ASPECT="9:16"
  elif grep -q 'data-width="1080".*data-height="1080"' "$HF_DIR/index.html" 2>/dev/null; then
    ASPECT="1:1"
  fi
fi
ASPECT="${ASPECT:-16:9}"

case "$ASPECT" in
  16:9) EXP_W=1920; EXP_H=1080; C_WH="384:216"; C_COLS=6; O_WH="480:270"; CAP_Y0="0.83" ;;
  9:16) EXP_W=1080; EXP_H=1920; C_WH="216:384"; C_COLS=8; O_WH="270:480"; CAP_Y0="0.73" ;;
  1:1)  EXP_W=1080; EXP_H=1080; C_WH="288:288"; C_COLS=6; O_WH="360:360"; CAP_Y0="0.83" ;;
  *) die "unsupported --aspect '$ASPECT' (expected 16:9, 9:16, or 1:1)" ;;
esac

QA_DIR="$PROJECT/work/qa"
mkdir -p "$QA_DIR"

PROBE_JSON="$(ffprobe -v error -show_entries stream=codec_type,width,height,r_frame_rate,duration -show_entries format=duration -of json "$VIDEO")"

GOT_W="$(printf '%s' "$PROBE_JSON" | jq -r '[.streams[] | select(.codec_type=="video")][0].width // 0')"
GOT_H="$(printf '%s' "$PROBE_JSON" | jq -r '[.streams[] | select(.codec_type=="video")][0].height // 0')"
RAW_FPS="$(printf '%s' "$PROBE_JSON" | jq -r '[.streams[] | select(.codec_type=="video")][0].r_frame_rate // "0/1"')"
VDUR="$(printf '%s' "$PROBE_JSON" | jq -r '([.streams[] | select(.codec_type=="video")][0].duration // .format.duration // "0")')"
HAS_AUDIO="$(printf '%s' "$PROBE_JSON" | jq -r 'if ([.streams[] | select(.codec_type=="audio")] | length) > 0 then "yes" else "no" end')"
ADUR="$(printf '%s' "$PROBE_JSON" | jq -r '([.streams[] | select(.codec_type=="audio")][0].duration // .format.duration // "0")')"

FPS_VAL="$(awk -v r="$RAW_FPS" 'BEGIN { split(r, a, "/"); d = (a[2] > 0 ? a[2] : 1); printf "%.2f", a[1] / d }')"

# 1. Export contact.jpg and opening.jpg for visual anti-slidedeck review
C_FPS="$(awk -v d="$VDUR" 'BEGIN { if (d <= 75) print 2; else if (d <= 150) print 1; else print 0.5 }')"
C_ROWS="$(awk -v d="$VDUR" -v f="$C_FPS" -v cols="$C_COLS" 'BEGIN { n = int(d * f + 0.999); if (n < 1) n = 1; r = int((n + cols - 1) / cols); if (r < 1) r = 1; print r }')"
OPEN_DUR="$(awk -v d="$VDUR" 'BEGIN { print (d < 3.0 ? d : 3.0) }')"

ffmpeg -v error -y -i "$VIDEO" -vf "fps=${C_FPS},scale=${C_WH},tile=${C_COLS}x${C_ROWS}" -frames:v 1 "$QA_DIR/contact.jpg"
ffmpeg -v error -y -t "$OPEN_DUR" -i "$VIDEO" -vf "fps=6,scale=${O_WH},tile=6x3" -frames:v 1 "$QA_DIR/opening.jpg"

# 2. Loudness and true peak (EBU R128)
EBUR_ERR="$(ffmpeg -i "$VIDEO" -af ebur128=peak=true -f null - 2>&1 || true)"
LUFS_VAL="$(printf '%s\n' "$EBUR_ERR" | awk '/I:[[:space:]]+-?[0-9.]+[[:space:]]+LUFS/ { val=$2 } END { print (val != "" ? val : "none") }')"
PEAK_VAL="$(printf '%s\n' "$EBUR_ERR" | awk 'tolower($1) == "peak:" { val=$2 } END { print (val != "" ? val : "none") }')"

# 3. Black gaps
BLACK_ERR="$(ffmpeg -i "$VIDEO" -vf "blackdetect=d=0.05:pix_th=0.08" -an -f null - 2>&1 || true)"
BLACK_GAPS="$(printf '%s\n' "$BLACK_ERR" | awk '
  match($0, /black_start:[0-9.]+[[:space:]]+black_end:[0-9.]+/) {
    s = substr($0, RSTART, RLENGTH)
    gsub(/black_start:/, "", s)
    gsub(/[[:space:]]+black_end:/, "-", s)
    out = (out ? out ", " : "") s "s"
  }
  END { print (out ? out : "none") }
')"

# 4. Upper-canvas motion liveliness (2 fps, 80x45 gray, top 36 rows excluding bottom caption band)
MOTION_RESULT="$(ffmpeg -v error -i "$VIDEO" -vf "fps=2,scale=80:45" -an -f rawvideo -pix_fmt gray - \
  | od -An -t u1 -v \
  | awk -v vdur="$VDUR" '
    {
      for (i = 1; i <= NF; i++) {
        pos = idx % 3600
        if (pos == 0 && idx > 0) {
          if (frame > 0) {
            diff = sum / 2880.0
            diffs[frame] = diff
            mean_sum += diff
            if (diff >= 0.25) {
              active++
              cur_frozen = 0
            } else {
              cur_frozen++
              if (cur_frozen > max_frozen) max_frozen = cur_frozen
            }
          }
          for (k = 0; k < 2880; k++) prev[k] = cur[k]
          sum = 0
          frame++
        }
        if (pos < 2880) {
          cur[pos] = $i
          if (frame > 0) {
            d = $i - prev[pos]
            if (d < 0) d = -d
            sum += d
          }
        }
        idx++
      }
    }
    END {
      if (idx >= 3600 && (idx % 3600) == 0) {
        if (frame > 0) {
          diff = sum / 2880.0
          mean_sum += diff
          if (diff >= 0.25) {
            active++
            cur_frozen = 0
          } else {
            cur_frozen++
            if (cur_frozen > max_frozen) max_frozen = cur_frozen
          }
        }
        total = frame
      } else {
        total = (frame > 0 ? frame - 1 : 0)
      }
      if (total < 1) {
        printf "1|short clip (%.2fs, <2 sampled intervals)\n", vdur
        exit
      }
      ratio = active / total
      mean_diff = mean_sum / total
      max_frozen_s = max_frozen / 2.0
      ok_frozen = (max_frozen < 8) ? 1 : 0
      ok_ratio = (vdur >= 8.0) ? ((ratio >= 0.65) ? 1 : 0) : 1
      ok = (ok_frozen && ok_ratio) ? 1 : 0
      printf "%d|active=%.0f%% (%d/%d), max_frozen=%.1fs (<4.0s), mean_diff=%.2f\n", ok, ratio * 100, active, total, max_frozen_s, mean_diff
    }
  ')"
MOTION_OK="${MOTION_RESULT%%|*}"
MOTION_DETAIL="${MOTION_RESULT#*|}"

# 5. HyperFrames check (lint, runtime, layout, contrast, caption-zone)
HF_OK="0"
HF_DETAIL="index.html not found"
HF_NOTES=""
if [ -f "$HF_DIR/index.html" ]; then
  HF_ARGS=("check" "$HF_DIR" "--json")
  if [ "$CAPTIONS_ON" = "1" ]; then
    HF_ARGS+=("--caption-zone=x0=0;y0=${CAP_Y0};x1=1;y1=1;severity=warning")
  fi
  set +e
  HF_OUT="$(HYPERFRAMES_SKIP_SKILLS=1 npx --yes hyperframes "${HF_ARGS[@]}" 2>/dev/null)"
  HF_RC=$?
  set -e
  HF_JSON_LINE="$(printf '%s\n' "$HF_OUT" | awk '/^[[:space:]]*\{/ { p=1 } p { print }')"
  if [ -n "$HF_JSON_LINE" ] && printf '%s' "$HF_JSON_LINE" | jq -e . >/dev/null 2>&1; then
    HF_ERRS="$(printf '%s' "$HF_JSON_LINE" | jq -r '([.lint.errorCount // 0, .runtime.errorCount // 0, .layout.errorCount // 0, .contrast.errorCount // 0] | add)')"
    HF_WARNS="$(printf '%s' "$HF_JSON_LINE" | jq -r '([.lint.warningCount // 0, .runtime.warningCount // 0, .layout.warningCount // 0, .contrast.warningCount // 0] | add)')"
    HF_NOTES="$(printf '%s' "$HF_JSON_LINE" | jq -r '
      ["lint","runtime","layout","contrast"] as $secs
      | [ $secs[] as $s | (.[$s].findings // [])[:6][] | "[\($s)/\(.severity // "info")] \(.message // .detail // .code // tostring)" ]
      | join("\n")
    ')"
    HF_DETAIL="errors=${HF_ERRS}, warnings=${HF_WARNS}"
    if [ "$HF_ERRS" = "0" ] && [ "$HF_RC" -eq 0 ]; then
      HF_OK="1"
    fi
  else
    HF_DETAIL="hyperframes check exited ${HF_RC}"
  fi
fi

# Evaluate all 10 checks
PASS_COUNT=0
TOTAL_CHECKS=10
REPORT_LINES=()

record_check() {
  local name="$1"
  local ok="$2"
  local detail="$3"
  if [ "$ok" = "1" ]; then
    PASS_COUNT=$((PASS_COUNT + 1))
    REPORT_LINES+=("- [x] ${name}: ${detail}")
  else
    REPORT_LINES+=("- [ ] ${name}: FAIL (${detail})")
  fi
}

SIZE_OK="0"
[ "$GOT_W" = "$EXP_W" ] && [ "$GOT_H" = "$EXP_H" ] && SIZE_OK="1"
record_check "Dimensions (${EXP_W}x${EXP_H})" "$SIZE_OK" "${GOT_W}x${GOT_H}"

FPS_OK="$(awk -v f="$FPS_VAL" 'BEGIN { print (f >= 29.95 && f <= 30.05) ? 1 : 0 }')"
record_check "Frame rate (30 fps)" "$FPS_OK" "${FPS_VAL} fps"

AUDIO_OK="0"
[ "$HAS_AUDIO" = "yes" ] && AUDIO_OK="1"
record_check "Audio stream present" "$AUDIO_OK" "$HAS_AUDIO"

AV_OK="$(awk -v v="$VDUR" -v a="$ADUR" -v has="$HAS_AUDIO" 'BEGIN { d = v - a; if (d < 0) d = -d; print (has == "yes" && d <= 0.05) ? 1 : 0 }')"
record_check "A/V duration sync (<= 50ms)" "$AV_OK" "video ${VDUR}s, audio ${ADUR}s"

DUR_OK="$(awk -v v="$VDUR" -v cap="$MAX_DURATION" 'BEGIN { print (v > 0 && v <= cap + 2.0) ? 1 : 0 }')"
record_check "Duration cap (<= ${MAX_DURATION}s + 2s grace)" "$DUR_OK" "${VDUR}s"

if [ "$UNVOICED" = "1" ]; then
  record_check "Loudness (unvoiced mode)" "1" "${LUFS_VAL} LUFS (unvoiced)"
else
  LUFS_OK="$(awk -v l="$LUFS_VAL" 'BEGIN { if (l == "none") print 0; else print (l >= -18.0 && l <= -14.0) ? 1 : 0 }')"
  record_check "Integrated loudness (-18 to -14 LUFS, target -16 LUFS)" "$LUFS_OK" "${LUFS_VAL} LUFS"
fi

PEAK_OK="$(awk -v p="$PEAK_VAL" 'BEGIN { if (p == "none") print 0; else if (tolower(p) == "-inf") print 1; else print (p <= -1.0) ? 1 : 0 }')"
record_check "True peak (<= -1.0 dBFS)" "$PEAK_OK" "${PEAK_VAL} dBFS"

BLACK_OK="0"
[ "$BLACK_GAPS" = "none" ] && BLACK_OK="1"
record_check "Zero black gaps" "$BLACK_OK" "$BLACK_GAPS"

record_check "Upper-canvas motion liveliness" "$MOTION_OK" "$MOTION_DETAIL"
record_check "HyperFrames check (lint/runtime/layout/contrast)" "$HF_OK" "$HF_DETAIL"

{
  printf '# QA Report: %s (%d/%d checks passed)\n\n' "$(basename "$VIDEO")" "$PASS_COUNT" "$TOTAL_CHECKS"
  for line in "${REPORT_LINES[@]}"; do
    printf '%s\n' "$line"
  done
  if [ -n "$HF_NOTES" ]; then
    printf '\n## HyperFrames findings\n%s\n' "$HF_NOTES"
  fi
  printf '\n## Visual review artifacts\n'
  printf -- '- Full contact sheet: `%s/contact.jpg`\n' "$QA_DIR"
  printf -- '- Opening 3s sheet: `%s/opening.jpg`\n' "$QA_DIR"
} > "$QA_DIR/report.md"

cat "$QA_DIR/report.md"
[ "$PASS_COUNT" -eq "$TOTAL_CHECKS" ] || exit 2
