class Quickie < Formula
  desc "Ephemeral quickies for agents"
  homepage "https://quickie.sh/"

  on_macos do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.4.0/quickie-darwin-arm64-0.4.0"
      sha256 "dc75f99d6058bfcb41bb327207d07e7c3deb2ef1ead3d9aec7864b0d6b04b7fb"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.4.0/quickie-darwin-amd64-0.4.0"
      sha256 "73ec93df281d5302a72c6fe899c9b0cd251c80ff3dd154500c0e72b7ef957a4f"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.4.0/quickie-linux-arm64-0.4.0"
      sha256 "7be0df11082e4fe13a9195958c716af63be6d13557040ec67acc2a58c7d82534"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.4.0/quickie-linux-amd64-0.4.0"
      sha256 "325e421e55f5ee8161c9fd1312bd7f75487176c1546ce569ff9c5600355a3d49"
    end
  end

  resource "codex-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.4.0/quickie-codex-plugin-0.4.0.zip"
    sha256 "a429a6cc8a46f55bd2526d066732d90c019575f28d6c8f594a7e4adfa434348c"
  end

  resource "claude-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.4.0/quickie-claude-plugin-0.4.0.zip"
    sha256 "fe37002dc7a8f3f977b9681b8bb334d112a25e3450fc5200cdfcdee6bc69c56a"
  end

  def install
    binary_name =
      if OS.mac?
        Hardware::CPU.arm? ? "quickie-darwin-arm64-#{version}" : "quickie-darwin-amd64-#{version}"
      elsif OS.linux?
        Hardware::CPU.arm? ? "quickie-linux-arm64-#{version}" : "quickie-linux-amd64-#{version}"
      else
        odie "Unsupported platform for quickie"
      end

    source_binary = buildpath/binary_name
    odie "Expected prebuilt binary missing: #{source_binary}" unless source_binary.exist?

    bin.install source_binary => "quickie"
    chmod 0755, bin/"quickie"
    bin.install_symlink "quickie" => "quicky"

    resource("codex-plugin").stage do
      # Homebrew enters the sole visible top-level directory ("skills") while
      # staging archives whose other top-level entries are dotfiles.
      source_root = (Pathname.pwd/".mcp.json").exist? ? Pathname.pwd : Pathname.pwd.parent
      (pkgshare/"plugins/codex/.codex-plugin").install source_root/".codex-plugin/plugin.json"
      (pkgshare/"plugins/codex").install source_root/".mcp.json", source_root/"skills"
    end
    resource("claude-plugin").stage do
      source_root = (Pathname.pwd/".mcp.json").exist? ? Pathname.pwd : Pathname.pwd.parent
      (pkgshare/"plugins/claude/.claude-plugin").install source_root/".claude-plugin/plugin.json"
      (pkgshare/"plugins/claude").install source_root/".mcp.json", source_root/"skills"
    end
  end

  def caveats
    messages = []
    home = Pathname(Dir.home)
    if (home/".codex").directory? &&
       !(home/".codex/plugins/cache/personal/quickie").directory?
      messages << "Codex detected. Install the Quickie plugin with:\n  quickie install --codex"
    end
    if (home/".claude").directory? &&
       !(home/".claude/skills/quickie").directory?
      messages << "Claude Code detected. Install the Quickie plugin with:\n  quickie install --claude"
    end
    messages.join("\n\n")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/quickie --version")
    assert_path_exists pkgshare/"plugins/codex/.codex-plugin/plugin.json"
    assert_match "--codex-push", (pkgshare/"plugins/codex/.mcp.json").read
    assert_path_exists pkgshare/"plugins/claude/.claude-plugin/plugin.json"
    assert_match "--channel", (pkgshare/"plugins/claude/.mcp.json").read
    assert_predicate bin/"quicky", :symlink?
  end
end
