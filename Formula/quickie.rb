class Quickie < Formula
  desc "Ephemeral quickies for agents"
  homepage "https://quickie.sh/"

  on_macos do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.2.2/quickie-darwin-arm64-0.2.2"
      sha256 "4ca98f3092736fd4ab273d5ffc6f75f6570a978ee2783330d40e1024ae969488"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.2.2/quickie-darwin-amd64-0.2.2"
      sha256 "b0227aa4940118472e477026bd8698a6eb0890f78b983fe4e2f4bd39eefabeea"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.2.2/quickie-linux-arm64-0.2.2"
      sha256 "2ecec9eb634cfc458848a8f36881e12a86cf843163554104e06eca3e4b71db42"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.2.2/quickie-linux-amd64-0.2.2"
      sha256 "48bd02a8ff25b7353c01be5a59306d3fa09f00f232b01b1c73924e15cad511c3"
    end
  end

  resource "codex-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.2.2/quickie-codex-plugin-0.2.2.zip"
    sha256 "55343f80d584958a2cbe1bf2373a8066a6d9fd24623f787cfb72c8a46281fa4b"
  end

  resource "claude-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.2.2/quickie-claude-plugin-0.2.2.zip"
    sha256 "ce3989e38e7caca28708ef157cc81d1c1b28ea32773d40bbfeec98342380d572"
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
      (pkgshare/"plugins/codex").install source_root/".mcp.json", source_root/"hooks", source_root/"skills"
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
    assert_path_exists pkgshare/"plugins/codex/hooks/hooks.json"
    assert_path_exists pkgshare/"plugins/claude/.claude-plugin/plugin.json"
    assert_predicate bin/"quicky", :symlink?
  end
end
