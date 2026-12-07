#!/bin/bash
while getopts ":n" option; do
    case "$option" in
        n)
            dry=1
            ;;
        *)
            usage
            ;;
    esac
done

find . -name '*.log' | while read -r file; do
    if [ -n "$dry" ]; then
        echo "$file"
    else
        rm "$file"
    fi
done
