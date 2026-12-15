{config, ...}: {
  services.pueue.enable = true;

  # Keep ad-hoc `npm install -g` packages out of mise's per-version Node
  # directories so they survive Node upgrades.
  home.sessionVariables.NPM_CONFIG_PREFIX = "${config.xdg.dataHome}/npm-global";

  # Language runtimes and agent CLIs, installed on demand by mise.
  # Tools resolve via shims on PATH (`home/base/path.nix`); Darwin supplies the
  # binary via Homebrew (`home/darwin/homebrew.nix`).
  programs.mise = {
    enable = true;
    enableBashIntegration = false;
    enableZshIntegration = false;
    enableFishIntegration = false;
    enableNushellIntegration = false;
    globalConfig = {
      tools = {
        bun = "1";
        node = "24";
        "npm:@earendil-works/pi-coding-agent" = "latest";
        "npm:@obelisk-apps/cli" = "latest";
        "npm:@openai/codex" = "latest";
        "npm:@agentclientprotocol/codex-acp" = "latest";
        "npm:agent-browser" = "latest";
        pnpm = "12";
      };
    };
  };
}
