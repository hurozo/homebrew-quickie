class Quickie < Formula
  desc "Ephemeral quickies for agents"
  homepage "https://quickie.sh/"

  on_macos do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.2.3/quickie-darwin-arm64-0.2.3"
      sha256 "46d56905c410792e0cbc10e5aa5e613a922c3b34945c8aab61f01ad81017edeb"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.2.3/quickie-darwin-amd64-0.2.3"
      sha256 "d65ba30a41e277d9c8ca4eb5feeb23cd777cccc231e67716d24d418d8dab6e14"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.2.3/quickie-linux-arm64-0.2.3"
      sha256 "ab218d0d4df02c86651113268ad82091a35f1f30da722e1eb9ac119a15acc992"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.2.3/quickie-linux-amd64-0.2.3"
      sha256 "e0da12c0c8034bf7dfbcd94d563856e89e15ea831b2d115689582156d7c15dd6"
    end
  end

  resource "codex-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.2.3/quickie-codex-plugin-0.2.3.zip"
    sha256 "d914fc3aed315a5d33d5cb3002cdc394cc79093423c9e46d939541d1840fab16"
  end

  resource "claude-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.2.3/quickie-claude-plugin-0.2.3.zip"
    sha256 "b1820f3d659c6e176bca5d816bf9647cfe510714cbe3528d17cc1cc7df989a8a"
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
