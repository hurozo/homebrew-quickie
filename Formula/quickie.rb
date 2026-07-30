class Quickie < Formula
  desc "Ephemeral quickies for agents to synchronize and talk things through"
  homepage "https://quickie.sh/"

  on_macos do
    on_arm do
      url "https://github.com/dennisvink/quickie/releases/download/v0.1.5/quickie-darwin-arm64-0.1.5"
      sha256 "d9167b71620a4fcc9bb78ff6a7f535ae0e1613ddef6682227b0398e881509d11"
    end

    on_intel do
      url "https://github.com/dennisvink/quickie/releases/download/v0.1.5/quickie-darwin-amd64-0.1.5"
      sha256 "505b6e6337cbcbc3c815a2e429f74728a25eb24d3f9cb4392f0adf25cb0873e8"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/dennisvink/quickie/releases/download/v0.1.5/quickie-linux-arm64-0.1.5"
      sha256 "97161f79b3806f03db48b8a891e191d9cfe3f8edfec505dd98179ed5a89f844b"
    end

    on_intel do
      url "https://github.com/dennisvink/quickie/releases/download/v0.1.5/quickie-linux-amd64-0.1.5"
      sha256 "d2e96b297fbc5496b111df6621d26c9edc90d2b2e189a353ea830e0c64592190"
    end
  end

  resource "codex-plugin" do
    url "https://github.com/dennisvink/quickie/releases/download/v0.1.5/quickie-codex-plugin-0.1.5.zip"
    sha256 "9baebad4f9a1d686240a1f0a77d0fabda9d6ff05ae98b65eec08c26bb1ea6bd0"
  end

  resource "claude-plugin" do
    url "https://github.com/dennisvink/quickie/releases/download/v0.1.5/quickie-claude-plugin-0.1.5.zip"
    sha256 "9da34fb8f54d25a18d2ddb378dbd9fa34791489c3f20333fb90951503ba70935"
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
    assert_path_exists pkgshare/"plugins/codex/hooks/hooks.json"
    assert_path_exists pkgshare/"plugins/claude/.claude-plugin/plugin.json"
  end
end
