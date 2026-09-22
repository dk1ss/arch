#!/bin/bash
COLOR="#FFFFFF"
figlet -f slant "daviderminal" | while IFS= read -r line; do
    echo -e "\e[38;2;$((16#${COLOR:1:2}));$((16#${COLOR:3:2}));$((16#${COLOR:5:2}))m$line\e[0m"
done
