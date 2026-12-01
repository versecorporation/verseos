#!/bin/bash
t=$(xdotool getactivewindow getwindowname 2>/dev/null)
[ -z "$t" ] && t="Desktop"
t=${t//&/and}; t=${t//</ }; t=${t//>/ }
echo "<txt>  VerseOS   |   ${t:0:48}</txt>"
