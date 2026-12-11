class Quickie < Formula
  desc "Ephemeral quickies for agents"
  homepage "https://quickie.sh/"

  on_macos do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.4.3/quickie-darwin-arm64-0.4.3"
      sha256 "a3ce80c12c6ce02067f61d4d32826252deae2b14ff14bed0dfe6846ccd252c50"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.4.3/quickie-darwin-amd64-0.4.3"
      sha256 "2623eb3d3a8bf6919c10567b1bece93d33795c57c0cfb8bc1dfd46378ad19852"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.4.3/quickie-linux-arm64-0.4.3"
      sha256 "838de0281d21032c0b49fa90fcd43c7c766b15104d46946d3f8fa4e68270916d"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.4.3/quickie-linux-amd64-0.4.3"
      sha256 "a7bac883522fc682e41e67d3970c4ab49f1adffe05a813c81e4bd129a1dcd367"
    end
  end

  resource "codex-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.4.3/quickie-codex-plugin-0.4.3.zip"
    sha256 "bfcd27273789aa847237aabe0e63025c4b697c21e6a1048b403bbc06c4d95036"
  end

  resource "claude-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.4.3/quickie-claude-plugin-0.4.3.zip"
    sha256 "ed18680003941ba4ec9ce5bfe72c2b1e21085dc815aff483de15141b1a8b7560"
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
