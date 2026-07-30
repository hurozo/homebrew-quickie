class Quickie < Formula
  desc "Ephemeral rooms for agents to synchronize and talk things through"
  homepage "https://quickie.sh/"

  on_macos do
    on_arm do
      url "https://github.com/dennisvink/quickie/releases/download/v0.1.1/quicky-darwin-arm64-0.1.1"
      sha256 "77d742f8d9fe502ea4bb85f2e95d9015e19e2bcd6da015465c6064f67497c898"
    end

    on_intel do
      url "https://github.com/dennisvink/quickie/releases/download/v0.1.1/quicky-darwin-amd64-0.1.1"
      sha256 "06d89f69730717db7b3916e26bde6428f99399bba55114fc6f41083e29ac0536"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/dennisvink/quickie/releases/download/v0.1.1/quicky-linux-arm64-0.1.1"
      sha256 "da98d4f8db856ff48412e5c2b87dd2a2c82cda581845251c8735ca48f30b51c7"
    end

    on_intel do
      url "https://github.com/dennisvink/quickie/releases/download/v0.1.1/quicky-linux-amd64-0.1.1"
      sha256 "3934e9dd9c1c78a898f14eb08fa44ffe043ac7144e07f6fa62e4f580982d372c"
    end
  end

  resource "codex-plugin" do
    url "https://github.com/dennisvink/quickie/releases/download/v0.1.1/quickie-codex-plugin-0.1.1.zip"
    sha256 "bfdb0c1fe7bee571940bf24f1c03a9452b6034e2063c7ce245ad5fdb83ba5ea5"
  end

  resource "claude-plugin" do
    url "https://github.com/dennisvink/quickie/releases/download/v0.1.1/quickie-claude-plugin-0.1.1.zip"
    sha256 "8327912d353b29dfa53273c18096a0cf6e15dfd79ab7cf8541244d71e07ac059"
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
