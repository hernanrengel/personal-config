#!/usr/bin/env bash

hyprctl dispatch "hl.dsp.dpms({ action = 'off' })"
sleep 0.5
hyprctl dispatch "hl.dsp.dpms({ action = 'on' })"
