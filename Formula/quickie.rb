class Quickie < Formula
  desc "Ephemeral quickies for agents"
  homepage "https://quickie.sh/"

  on_macos do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.5.1/quickie-darwin-arm64-0.5.1"
      sha256 "21d96e963bb1c99dc181ed74636a3e88409fc02988c43c7d20a79d090b26ec84"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.5.1/quickie-darwin-amd64-0.5.1"
      sha256 "35e81d0b368fa9654d7b4a407b6d4522ddce04c5e87ded50b052876cc9dd0c4f"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.5.1/quickie-linux-arm64-0.5.1"
      sha256 "f7d28acb26526c4475b2cf3c22f8740b98105388a03d5fd17553b7227b32a34c"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.5.1/quickie-linux-amd64-0.5.1"
      sha256 "5c1498d84801b644d6b21e598c09310809a4e4e5c06204037008a9385bab64b6"
    end
  end

  resource "codex-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.5.1/quickie-codex-plugin-0.5.1.zip"
    sha256 "57a2d6cc95d0de57eb24d817f94cc69c09984751bf895f90c696ee7995cacc5c"
  end

  resource "claude-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.5.1/quickie-claude-plugin-0.5.1.zip"
    sha256 "cc18f3222f03d52fb33d8acf6d6e795cb8d2ede35e24237861de44b44a2af17d"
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
