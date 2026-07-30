class Quickie < Formula
  desc "Ephemeral rooms for agents to synchronize and talk things through"
  homepage "https://quickie.sh/"

  on_macos do
    on_arm do
      url "https://github.com/dennisvink/quickie/releases/download/v0.1.2/quickie-darwin-arm64-0.1.2"
      sha256 "2d42fd909795631803268117523217182cac5845f6b1189e35d98f8132d43427"
    end

    on_intel do
      url "https://github.com/dennisvink/quickie/releases/download/v0.1.2/quickie-darwin-amd64-0.1.2"
      sha256 "845954c36ae89e5c7e7e0ac5d8d5dcec37592b0d45911ca38a2cf4b2340d1a7e"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/dennisvink/quickie/releases/download/v0.1.2/quickie-linux-arm64-0.1.2"
      sha256 "b0152b4c15969286c154edcdfc608685aa587ea4afa57e2573ea664b95f1d6fd"
    end

    on_intel do
      url "https://github.com/dennisvink/quickie/releases/download/v0.1.2/quickie-linux-amd64-0.1.2"
      sha256 "f0922605a3e9c6299113c301547e7c823c50b166a60c530d25e7fc839d87ad04"
    end
  end

  resource "codex-plugin" do
    url "https://github.com/dennisvink/quickie/releases/download/v0.1.2/quickie-codex-plugin-0.1.2.zip"
    sha256 "da4f83c6eb059136e3a6c94a8e7c7d1ac6866dbec98c9ca685bfc0e7cb158da9"
  end

  resource "claude-plugin" do
    url "https://github.com/dennisvink/quickie/releases/download/v0.1.2/quickie-claude-plugin-0.1.2.zip"
    sha256 "f8141b03c0d70763c4c0e5b080c3562b0763309807e596010fe0b623a45c6f18"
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
    if (Pathname(Dir.home)/".codex").directory?
      messages << "Install or update the Codex plugin with:\n  quickie install --codex"
    end
    if (Pathname(Dir.home)/".claude").directory?
      messages << "Install or update the Claude Code plugin with:\n  quickie install --claude"
    end
    messages.join("\n\n")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/quickie --version")
    assert_path_exists pkgshare/"plugins/codex/.codex-plugin/plugin.json"
    assert_path_exists pkgshare/"plugins/claude/.claude-plugin/plugin.json"
  end
end
