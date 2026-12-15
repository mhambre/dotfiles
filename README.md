# dotfiles

My personal dotfiles. This is mainly targeted towards Fedora w/ GNOME, but mostly supports
MacOS as well (with the caveat that things like the fonts need to be configured differently).

## Included Configurations/Tools

- Fully prepared NeoVim configuration combining the aspects of VSCode that I enjoyed
  with fixes and tooling for the areas I despised.
- Bash configuration + non-specific aliases I use across all of my systems.
- Tmux configuration
- Agent configurations for Codex, Copilot, and Claude
- Tools and scripts I use on a daily basis for tasks like profiling, debugging, and general development.
- Ghostty terminal configuration.
- Node package management used across the aforementioned various tools and scripts.
- Devcontainer configuration tooling for quickly spinning up a development environment with 
  the above tooling pre-installed.

## New system setup

1. Install Git.
   Clone the repository with `git clone https://github.com/mhambre/dotfiles.git`.
2. Install the applications you plan to use, such as Neovim, tmux, and Ghostty.
   Use [`.packages`](.packages) as a list of additional tools.
3. Move existing files and directories at the destination paths to a backup location.
   Copy `.bashrc` and `.tmux.conf` from the repository to your home directory.
   If `~/.config` does not exist, create it.
   Use `ln -s` to link `.bashrc.d`, `.config/nvim`, and `.config/ghostty` from the
   repository to the same paths in your home directory.
   Use absolute paths for the files and directories in the repository.
4. If you use Claude Code, Codex, or Copilot CLI, use `bash .scripts/link-agents.sh`
   from the repository directory to install the shared configuration.
5. If you use the Node tools, install Node.js 22 or later.
   From the repository directory, use `npm run install:global` to install those tools.
6. Start a new Bash shell to load the configuration.

## TODO

- [ ] Simple vimscript configuration for a minimal quick-install Vim experience on new systems.
