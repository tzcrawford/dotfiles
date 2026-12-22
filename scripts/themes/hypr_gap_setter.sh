#!/usr/bin/env bash

# Hyprland only. The sway config does this with sway's own gaps command.

# getoption gives the four sides, e.g. "7 7 7 7"
gaps_in=$(hyprctl -j getoption general:gaps_in | jq -r '.css' | awk '{print $1}')
gaps_out=$(hyprctl -j getoption general:gaps_out | jq -r '.css' | awk '{print $1}')

# set_gaps <gaps_in|gaps_out> <pixels>
function set_gaps () {
    local pixels=$2
    [ "$pixels" -lt 0 ] && pixels=0
    hyprctl eval "hl.config({ general = { $1 = $pixels } })"
}

function inc_gaps_in () {
    set_gaps gaps_in $((gaps_in+2))
}

function dec_gaps_in () {
    set_gaps gaps_in $((gaps_in-2))
}

function inc_gaps_out () {
    set_gaps gaps_out $((gaps_out+2))
}

function dec_gaps_out () {
    set_gaps gaps_out $((gaps_out-2))
}

function reset_gaps () {
    set_gaps gaps_out 18
    set_gaps gaps_in 7
}
function zero_gaps () {
    set_gaps gaps_out 0
    set_gaps gaps_in 0
}

while [[ $# -gt 0 ]]; do
    case $1 in
        --inc_gaps_in)   inc_gaps_in;   shift ;;
        --dec_gaps_in)   dec_gaps_in;   shift ;;
        --inc_gaps_out)  inc_gaps_out;  shift ;;
        --dec_gaps_out)  dec_gaps_out;  shift ;;
        --reset_gaps)    reset_gaps;   shift ;;
        --zero_gaps)     zero_gaps;    shift ;;
        *)               printf "Error: Unknown option %s" "$1"; exit 1 ;;
    esac
done

