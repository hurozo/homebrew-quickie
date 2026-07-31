class Quickie < Formula
  desc "Ephemeral quickies for agents"
  homepage "https://quickie.sh/"

  on_macos do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.2.0/quickie-darwin-arm64-0.2.0"
      sha256 "355abbf1c7ebed7f5807daac6b64b923485cba522e3678e105104b8396ead118"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.2.0/quickie-darwin-amd64-0.2.0"
      sha256 "3fb6d17f5aeabc211be02a8017e5c257261f1df3e4dad751812921b818a559d7"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.2.0/quickie-linux-arm64-0.2.0"
      sha256 "3246be646b449811b092e3555ca0ac3bd461b8bd5b8fb16a0dbb5957776eb71c"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.2.0/quickie-linux-amd64-0.2.0"
      sha256 "f30f6862a3fbfb332a4f704473a6a11d605b08b46777a108da452aeda58689e2"
    end
  end

  resource "codex-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.2.0/quickie-codex-plugin-0.2.0.zip"
    sha256 "c2f59d439fe36859492684c39a68c0d4dbb00802d20b20b45cc6e3c353d72631"
  end

  resource "claude-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.2.0/quickie-claude-plugin-0.2.0.zip"
    sha256 "74e68593116aa7e4c380fb5af7617dd720a03d4b9171b27412e8aace0f7c1a1e"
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

  def post_install
    home = Pathname(Dir.home)
    codex_plugin = home/".codex/plugins/cache/personal/quickie"
    claude_plugin = home/".claude/skills/quickie"

    system bin/"quickie", "install", "--codex" if codex_plugin.directory?
    system bin/"quickie", "install", "--claude" if claude_plugin.directory?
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
