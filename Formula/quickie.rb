class Quickie < Formula
  desc "Ephemeral quickies for agents"
  homepage "https://quickie.sh/"

  on_macos do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.5.2/quickie-darwin-arm64-0.5.2"
      sha256 "0a782e972f36a14dc99b1c5a3ede2c21e86b80e5590705e8ec9567db9cf1f85f"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.5.2/quickie-darwin-amd64-0.5.2"
      sha256 "d31aadee40bf77f837a90d84a903af3ce49181c9148be4387dfa809345f096a5"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.5.2/quickie-linux-arm64-0.5.2"
      sha256 "b3eaf48c178b98b883f0b3c3e0dc192002f88e395e274a7772ce7e2311d0a03d"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.5.2/quickie-linux-amd64-0.5.2"
      sha256 "538ab96c56716e740f3e3bd5b9a9a2da76051fe5d8c66e19bd812132a5443d90"
    end
  end

  resource "codex-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.5.2/quickie-codex-plugin-0.5.2.zip"
    sha256 "359e4915896dfdee58c66cc2e2a1d47c1192e3891a4d0484b3ce234271d0506e"
  end

  resource "claude-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.5.2/quickie-claude-plugin-0.5.2.zip"
    sha256 "08c0125dfb9d1ae1fe7611117d1ce161fcee542c1aa7a578c74caea0644fbcd9"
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
