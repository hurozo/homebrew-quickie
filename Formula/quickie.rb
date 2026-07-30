class Quickie < Formula
  desc "Ephemeral quickies for agents to synchronize and talk things through"
  homepage "https://quickie.sh/"

  on_macos do
    on_arm do
      url "https://github.com/dennisvink/quickie/releases/download/v0.1.3/quickie-darwin-arm64-0.1.3"
      sha256 "0853cd982faf2e95b8d2dea9b28ec4efe12abbd8e8f2be9bb72b14984d527b8f"
    end

    on_intel do
      url "https://github.com/dennisvink/quickie/releases/download/v0.1.3/quickie-darwin-amd64-0.1.3"
      sha256 "055898874a544a8265dab2cb3a7f51d8be6da0f4ee5cc6e36982b6706d15c887"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/dennisvink/quickie/releases/download/v0.1.3/quickie-linux-arm64-0.1.3"
      sha256 "25a54338d0ebe814bc92baedf28e0d4fda16dc6ffc86705112d72f78907a9a42"
    end

    on_intel do
      url "https://github.com/dennisvink/quickie/releases/download/v0.1.3/quickie-linux-amd64-0.1.3"
      sha256 "79fabe2d8aefe67a2adfcab44003b8418681d19712e8233382afc67bcc401e58"
    end
  end

  resource "codex-plugin" do
    url "https://github.com/dennisvink/quickie/releases/download/v0.1.3/quickie-codex-plugin-0.1.3.zip"
    sha256 "d1ad48ca3c571be4c5afd8974d76c4d90c2109fdf170652417db1684c494df03"
  end

  resource "claude-plugin" do
    url "https://github.com/dennisvink/quickie/releases/download/v0.1.3/quickie-claude-plugin-0.1.3.zip"
    sha256 "0d1acd6f1e50d143b10547e37617b5e44b540299591ecc9698c2e22b9d434b7e"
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
