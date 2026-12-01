#!/bin/bash
t=$(xdotool getactivewindow getwindowname 2>/dev/null)
[ -z "$t" ] && t="Desktop"
t=${t//&/and}; t=${t//</ }; t=${t//>/ }
echo "<img>/usr/share/verseos/verseos-mark-16.png</img>"
echo "<txt> VerseOS  |  ${t:0:48}</txt>"
