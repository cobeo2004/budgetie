#!/usr/bin/env zsh

source .env

if [[ $@ == "setup" ]]; then
  mix setup
  mix phx.server
elif [[ $@ == "test" ]]; then
  mix test
else
  mix phx.server
fi
