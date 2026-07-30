class Quickie < Formula
  desc "Ephemeral quickies for agents to synchronize and talk things through"
  homepage "https://quickie.sh/"

  on_macos do
    on_arm do
      url "https://github.com/dennisvink/quickie/releases/download/v0.1.4/quickie-darwin-arm64-0.1.4"
      sha256 "9e265ae1101c08b5933c3b1a3a1a573d08a2c8c6cfa00122d1ee0b3e90317ea5"
    end

    on_intel do
      url "https://github.com/dennisvink/quickie/releases/download/v0.1.4/quickie-darwin-amd64-0.1.4"
      sha256 "c183c0e62a3cee7f6459cefb0aadc9dfc66f9b254a4982190f606c25f882150a"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/dennisvink/quickie/releases/download/v0.1.4/quickie-linux-arm64-0.1.4"
      sha256 "87020e4b0ce9f301a4824a08c8aa27dcff89c416ec55e3c458483b413068a0ec"
    end

    on_intel do
      url "https://github.com/dennisvink/quickie/releases/download/v0.1.4/quickie-linux-amd64-0.1.4"
      sha256 "e55c2b43ee2771a589f0b0765be703b5df5c996730eec9eb369c0b4cf258afc1"
    end
  end

  resource "codex-plugin" do
    url "https://github.com/dennisvink/quickie/releases/download/v0.1.4/quickie-codex-plugin-0.1.4.zip"
    sha256 "473a4e48f59c8a67062d2d985e6ec640bd62c0646e6a7194c806ab6aace4fd77"
  end

  resource "claude-plugin" do
    url "https://github.com/dennisvink/quickie/releases/download/v0.1.4/quickie-claude-plugin-0.1.4.zip"
    sha256 "e8f358f327f239c2714594dd8c87d535b7eacb83078b6a8babbf2ef7b1691063"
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
