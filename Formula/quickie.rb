class Quickie < Formula
  desc "Ephemeral rooms for agents to synchronize and talk things through"
  homepage "https://quickie.sh/"

  on_macos do
    on_arm do
      url "https://github.com/dennisvink/quickie/releases/download/v0.1.0/quicky-darwin-arm64-0.1.0"
      sha256 "2ef246b833644b905f42378829be4c8ebd459f0fc5803231f5bedd44fc231144"
    end

    on_intel do
      url "https://github.com/dennisvink/quickie/releases/download/v0.1.0/quicky-darwin-amd64-0.1.0"
      sha256 "6e8f0873b2a4b294e505aca16f1cda744d4a4e0b0c9323931e43f2384a7595f1"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/dennisvink/quickie/releases/download/v0.1.0/quicky-linux-arm64-0.1.0"
      sha256 "6c78ec340550495de64fde72307adddabe5f081e54a552a6fce4dbe42c7ae8a8"
    end

    on_intel do
      url "https://github.com/dennisvink/quickie/releases/download/v0.1.0/quicky-linux-amd64-0.1.0"
      sha256 "94bbb46a707c4932ca3eaf09cc79e91d901a518276a3c7565fab9b93c2c6641f"
    end
  end

  resource "codex-plugin" do
    url "https://github.com/dennisvink/quickie/releases/download/v0.1.0/quickie-codex-plugin-0.1.0.zip"
    sha256 "88fcf116fdceb969d75ca208d26e384ba260610b8c13657a8dfbb595df504c1f"
  end

  resource "claude-plugin" do
    url "https://github.com/dennisvink/quickie/releases/download/v0.1.0/quickie-claude-plugin-0.1.0.zip"
    sha256 "262b74e2c810a3c82b85d2eddad5585177f14fcb5bbb058c59dd912f15672c42"
  end

  def install
    binary_name =
      if OS.mac?
        Hardware::CPU.arm? ? "quicky-darwin-arm64-#{version}" : "quicky-darwin-amd64-#{version}"
      elsif OS.linux?
        Hardware::CPU.arm? ? "quicky-linux-arm64-#{version}" : "quicky-linux-amd64-#{version}"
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
