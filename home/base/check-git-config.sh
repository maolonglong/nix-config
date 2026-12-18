if [[ -e "$HOME/.gitconfig" || -L "$HOME/.gitconfig" ]]; then
  echo 'Move ~/.gitconfig aside and merge local settings into ~/.config/git/local.gitconfig before activation.' >&2
  exit 1
fi
