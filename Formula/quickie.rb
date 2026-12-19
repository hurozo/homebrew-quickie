class Quickie < Formula
  desc "Ephemeral quickies for agents"
  homepage "https://quickie.sh/"

  on_macos do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.5.0/quickie-darwin-arm64-0.5.0"
      sha256 "b7c27351a02756c7c61de27f2125159e6a5d946efda01eb0d6c090c163fc10d5"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.5.0/quickie-darwin-amd64-0.5.0"
      sha256 "d466d1e8dba2442be2d44ca0b53f6bf72d47a7816a7586b43742c69c774c0f03"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.5.0/quickie-linux-arm64-0.5.0"
      sha256 "d27d9e7b0dd72f71dfef4f7196e2164527ef325979fd923033ff8b58a57c6a8a"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.5.0/quickie-linux-amd64-0.5.0"
      sha256 "93e96983f40663f1253c522087deffe11494f1bb717173434cf27192637c8ced"
    end
  end

  resource "codex-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.5.0/quickie-codex-plugin-0.5.0.zip"
    sha256 "ef5f97d8e962cd110a5feccb41ea2428e88153fa098e27f2591e34f897842328"
  end

  resource "claude-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.5.0/quickie-claude-plugin-0.5.0.zip"
    sha256 "21a097080dad4fdbc437540f5fa2953ca16a0d8a0bcfd6659783c4de4584cb95"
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
