{ inputs, ... }:
{
  flake.modules.homeManager.claude =
    {
      config,
      pkgs,
      ...
    }:
    {
      programs.claude-code = {
        enable = true;
        configDir = "${config.xdg.configHome}/claude";
        agentsDir = ./agents;
        hooksDir = ./hooks;
        skills = ./skills;
        lspServers = {
          typescript = {
            args = [
              "--stdio"
            ];
            command = "${pkgs.typescript-language-server}/bin/typescript-language-server";
            extensionToLanguage = {
              ".js" = "javascript";
              ".ts" = "typescript";
            };
          };
          clangd = {
            command = "${pkgs.clang-tools}/bin/clangd";
            args = [
              "--background-index"
              "--clang-tidy"
            ];
            extensionToLanguage = {
              ".c" = "c";
              ".h" = "cpp";
              ".cpp" = "cpp";
              ".cc" = "cpp";
              ".cxx" = "cpp";
              ".hpp" = "cpp";
              ".hh" = "cpp";
            };
          };
        };
        marketplaces = {
          inherit (inputs) claude-plugins-official devils-advocate;
        };
        mcpServers = {
          context7 = {
            command = "${pkgs.nodejs}/bin/npx";
            args = [
              "-y"
              "@upstash/context7-mcp"
            ];
          };
          nixos = {
            command = "${pkgs.uv}/bin/uvx";
            args = [ "mcp-nixos" ];
          };
        };
        outputStyles = {
          terse = ./output-styles/terse.md;
        };
        settings = {
          statusLine = {
            type = "command";
            command = "python3 ${./statusline.py}";
            padding = 0;
          };
          theme = "dark";
          permissions = {
            allow = [
              "Bash(nix search *)"
              "Bash(* --help)"
              "Bash(* --version)"
            ];
            defaultMode = "plan";
          };
          model = "opus";
          effortLevel = "xhigh";
          showThinkingSummaries = true;
          enabledPlugins = {
            "remember@claude-plugins-official" = true;
            "frontend-design@claude-plugins-official" = true;
            "code-simplifier@claude-plugins-official" = true;
            "skill-creator@claude-plugins-official" = true;
            "claude-md-management@claude-plugins-official" = true;
            "feature-dev@claude-plugins-official" = true;
            "security-guidance@claude-plugins-official" = true;
            "claude-code-setup@claude-plugins-official" = true;
            "superpowers@claude-plugins-official" = true;
            "hookify@claude-plugins-official" = true;
          };
          hooks = {
            SessionStart = [
              {
                hooks = [
                  {
                    command = "bash '${config.programs.claude-code.configDir}/hooks/herdr-agent-state.sh' session";
                  }
                ];
                matcher = "*";
              }
            ];
          };
        };
      };
    };
}
