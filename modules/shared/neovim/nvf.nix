{
  lib,
  config,
  pkgs,
  ...
}: let
  flavor = lib.toLower config.TM.styles.flavor or "Mocha";
  enableDAP = false;
in {
  vim = {
    package = pkgs.neovim-unwrapped.override {inherit (pkgs.llvmPackages) stdenv;};
    clipboard = {
      enable = config.TM.isGui or true;
      registers = "unnamedplus";
      providers = {
        xsel.enable = false;
        wl-copy = {
          enable = true;
          package = pkgs.wl-clipboard;
        };
      };
    };
    viAlias = true;
    vimAlias = true;
    debugMode = {
      enable = false;
      level = 16;
      logFile = "/tmp/nvim.log";
    };

    spellcheck = {
      enable = true;
    };

    lsp = {
      enable = true;
      formatOnSave = true;
      lspkind.enable = false;
      lightbulb.enable = true;
      lspsaga.enable = false;
      trouble.enable = true;
      lspSignature.enable = true;
      otter-nvim.enable = true;
      nvim-docs-view.enable = true;
    };

    debugger = {
      nvim-dap = {
        enable = enableDAP;
        ui.enable = enableDAP;
      };
    };

    languages = {
      inherit enableDAP;
      enableFormat = true;
      enableTreesitter = true;
      enableExtraDiagnostics = true;

      nix.enable = pkgs.nil.version != "2025-06-13";
      markdown.enable = true;

      bash.enable = true;
      clang.enable = false;
      css.enable = false;
      html.enable = false;
      # Currently broken & rarely used
      sql.enable = false;
      java.enable = false;
      kotlin.enable = false;
      go.enable = true;
      lua.enable = true;
      zig.enable = false;
      python.enable = true;
      typst.enable = false;
      rust = {
        enable = true;
        extensions.crates-nvim.enable = true;
      };

      # Language modules that are not as common.
      assembly.enable = false;
      astro.enable = false;
      nu.enable = false;
      csharp.enable = false;
      julia.enable = false;
      vala.enable = false;
      scala.enable = false;
      r.enable = false;
      gleam.enable = false;
      dart.enable = false;
      ocaml.enable = false;
      elixir.enable = false;
      haskell.enable = false;
      ruby.enable = false;

      svelte.enable = false;

      nim.enable = pkgs.stdenv.hostPlatform.isLinux;
    };

    visuals = {
      nvim-scrollbar.enable = true;
      nvim-web-devicons.enable = true;
      nvim-cursorline.enable = true;
      cinnamon-nvim.enable = true;
      fidget-nvim.enable = true;

      highlight-undo.enable = true;
      indent-blankline.enable = true;

      # Fun
      cellular-automaton.enable = false;
    };

    statusline = {
      lualine = {
        enable = true;
        setupOpts.options.theme = "catppuccin";
        integrations.breadcrumbs = {
          nvim-navic.enable = true;
          navbuddy.enable = true;
        };
      };
    };

    theme = {
      enable = true;
      name = "catppuccin";
      style = flavor;
      transparent = false;
    };

    autopairs.nvim-autopairs.enable = true;

    autocomplete.nvim-cmp.enable = true;
    snippets.luasnip.enable = true;

    filetree = {
      neo-tree = {
        enable = true;
      };
    };

    tabline = {
      nvimBufferline.enable = true;
    };

    treesitter = {
      context = {
        enable = true;
        setupOpts = {
          max_lines = 3; # Unlimited by default for some awful reason
          multiline_threshold = 1; # Only show the first line of each scope
        };
      };
      indent.enable = false;
      grammars = pkgs.vimPlugins.nvim-treesitter.allGrammars;
    };

    binds = {
      whichKey.enable = true;
      cheatsheet.enable = true;
    };

    telescope.enable = true;

    git = {
      enable = true;
      gitsigns.enable = true;
      gitsigns.codeActions.enable = false; # throws an annoying debug message
    };

    dashboard = {
      dashboard-nvim.enable = false;
      alpha.enable = true;
    };

    notify = {
      nvim-notify.enable = true;
    };

    projects = {
      project-nvim.enable = true;
    };

    utility = {
      ccc.enable = false;
      vim-wakatime.enable = false;
      icon-picker.enable = true;
      surround.enable = true;
      diffview-nvim.enable = true;
      yanky-nvim.enable = false;
      motion = {
        hop.enable = true;
        leap.enable = true;
        precognition.enable = true;
      };

      images = {
        image-nvim.enable = true;
      };
    };

    notes = {
      obsidian.enable = true;
      neorg.enable = false;
      orgmode.enable = false;
      todo-comments.enable = true;
    };

    terminal = {
      toggleterm = {
        enable = true;
        lazygit.enable = true;
      };
    };

    ui = {
      borders.enable = true;
      noice.enable = true;
      colorizer.enable = true;
      modes-nvim.enable = false; # the theme looks terrible with catppuccin
      illuminate.enable = true;
      smartcolumn = {
        enable = true;
        setupOpts.custom_colorcolumn = {
          # this is a freeform module, it's `buftype = int;` for configuring column position
          nix = "110";
          ruby = "120";
          java = "130";
          go = [
            "90"
            "130"
          ];
        };
      };
      fastaction.enable = true;
    };

    assistant = {
      chatgpt.enable = false;
      copilot = {
        enable = false;
        cmp.enable = true;
      };
    };

    session = {
      nvim-session-manager.enable = false;
    };

    gestures = {
      gesture-nvim.enable = false;
    };

    comments = {
      comment-nvim.enable = true;
    };

    presence = {
      neocord.enable = false;
    };
  };
}
