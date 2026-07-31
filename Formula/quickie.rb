class Quickie < Formula
  desc "Ephemeral quickies for agents"
  homepage "https://quickie.sh/"

  on_macos do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.2.4/quickie-darwin-arm64-0.2.4"
      sha256 "d920cb6b87104418017d6675d174a91fd1756d0d426a48279ef1d756c2d72f07"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.2.4/quickie-darwin-amd64-0.2.4"
      sha256 "321a698a201d98cb5a2045548226050b8360a1fa1d35abeba49a0a93676218dd"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.2.4/quickie-linux-arm64-0.2.4"
      sha256 "a4fc128c4305bb41a3852c94f6081fcde9afe8c068941be680b730bb9716b9ef"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.2.4/quickie-linux-amd64-0.2.4"
      sha256 "d587737ba810ba8396aeeee5ab4abc36c27c0f9fa40be3987fd96ac794ed67e4"
    end
  end

  resource "codex-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.2.4/quickie-codex-plugin-0.2.4.zip"
    sha256 "eb2b08f4ee9108a01edd85259ff5b090084ed751c340a2fe29d60115daaa1960"
  end

  resource "claude-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.2.4/quickie-claude-plugin-0.2.4.zip"
    sha256 "e14205e73e5a06f4f06fd96dc1d5396901b0a7223e7bf7ceb939330f5536e4ec"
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
