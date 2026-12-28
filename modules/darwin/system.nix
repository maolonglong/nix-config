{inputs, ...}: {
  # Home Manager runs compinit after extending fpath, and Starship owns the
  # prompt, so skip the redundant system-wide compinit and prompt setup.
  programs.zsh = {
    enableGlobalCompInit = false;
    enableBashCompletion = false;
    promptInit = "";
  };

  system = {
    configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;

    # Leave time.timeZone unset so macOS can follow the location. This runs
    # under `set -e` before Homebrew and Home Manager, so a failed write must
    # not abort activation.
    # `_timed` owns this plist; writing as root replaces it with a root-owned file.
    activationScripts.time.text = ''
      if ! sudo --user=_timed -- /usr/bin/defaults write /private/var/db/timed/Library/Preferences/com.apple.timed TMAutomaticTimeZoneEnabled -bool true; then
        echo >&2 'warning: could not enable automatic time zone'
      fi
    '';

    defaults = {
      menuExtraClock.Show24Hour = true;
      hitoolbox.AppleFnUsageType = "Do Nothing";

      dock = {
        autohide = false;
        "mru-spaces" = false;
      };

      finder = {
        _FXShowPosixPathInTitle = true;
        _FXSortFoldersFirst = true;
        AppleShowAllExtensions = true;
        AppleShowAllFiles = true;
        FXDefaultSearchScope = "SCcf"; # search the current folder
        FXEnableExtensionChangeWarning = false;
        QuitMenuItem = true;
        ShowExternalHardDrivesOnDesktop = true;
        ShowHardDrivesOnDesktop = true;
        ShowMountedServersOnDesktop = true;
        ShowPathbar = true;
        ShowRemovableMediaOnDesktop = true;
        ShowStatusBar = true;
      };

      screencapture = {
        location = "~/Desktop";
        type = "png";
      };

      screensaver = {
        askForPassword = true;
        askForPasswordDelay = 0;
      };

      spaces."spans-displays" = false;

      WindowManager = {
        EnableStandardClickToShowDesktop = false;
        StandardHideDesktopIcons = false;
        HideDesktop = false;
        StageManagerHideWidgets = false;
        StandardHideWidgets = false;
      };

      trackpad = {
        Clicking = true;
        TrackpadRightClick = true;
        TrackpadThreeFingerDrag = true;
      };

      NSGlobalDomain = {
        "com.apple.swipescrolldirection" = true;
        "com.apple.sound.beep.feedback" = 0;
        AppleKeyboardUIMode = 2;
        ApplePressAndHoldEnabled = false;
        AppleSpacesSwitchOnActivate = true;
        AppleWindowTabbingMode = "always";
        # Region-derived units. Typed options; locale alone does not always rewrite them.
        AppleMeasurementUnits = "Centimeters";
        AppleMetricUnits = 1;
        AppleTemperatureUnit = "Celsius";
        InitialKeyRepeat = 15;
        KeyRepeat = 2;
        NSAutomaticCapitalizationEnabled = false;
        NSAutomaticDashSubstitutionEnabled = false;
        NSAutomaticPeriodSubstitutionEnabled = false;
        NSAutomaticQuoteSubstitutionEnabled = false;
        NSAutomaticSpellingCorrectionEnabled = false;
        NSNavPanelExpandedStateForSaveMode = true;
        NSNavPanelExpandedStateForSaveMode2 = true;
      };

      # Keys without a typed nix-darwin option.
      CustomUserPreferences = {
        NSGlobalDomain = {
          WebKitDeveloperExtras = true;
          AppleLanguages = ["zh-Hans-CN" "en-US"];
          AppleLocale = "zh_CN";
          AKLastLocale = "zh_CN";
        };
        "com.apple.desktopservices" = {
          DSDontWriteNetworkStores = true;
          DSDontWriteUSBStores = true;
        };
        "com.apple.AdLib".allowApplePersonalizedAdvertising = false;
        "com.apple.ImageCapture".disableHotPlug = true;
      };

      loginwindow = {
        GuestEnabled = false;
        SHOWFULLNAME = true;
      };
    };
  };

  environment.variables.EDITOR = "vim";
}
