class Quickie < Formula
  desc "Ephemeral quickies for agents"
  homepage "https://quickie.sh/"

  on_macos do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.2.1/quickie-darwin-arm64-0.2.1"
      sha256 "9ca0b512b5efeff1cfdda19f4262cd6d663b560e9e7d2c679bcb01766966df90"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.2.1/quickie-darwin-amd64-0.2.1"
      sha256 "8cdebc28a496b4b0f586bc7b56f15768bbaf149fd4c7949f4931bc814e553340"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.2.1/quickie-linux-arm64-0.2.1"
      sha256 "2e12a8538788c6d53658ce1496ba01141d097deb7d7a858c85ed276e364cd6e3"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.2.1/quickie-linux-amd64-0.2.1"
      sha256 "9513b8099cb0434cf31f5789823d84936a5db8631bde71258685a3a7d45528b9"
    end
  end

  resource "codex-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.2.1/quickie-codex-plugin-0.2.1.zip"
    sha256 "f32e631bc25fb69c47ff10492e2608ef0a4000e47cb9c98c168653bf5c3c8c04"
  end

  resource "claude-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.2.1/quickie-claude-plugin-0.2.1.zip"
    sha256 "d4d7995d35de44ab6746f619f15517b80b932bfe1b646aec3a8caa04643d250c"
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
