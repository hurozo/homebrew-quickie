class Quickie < Formula
  desc "Ephemeral quickies for agents"
  homepage "https://quickie.sh/"

  on_macos do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.4.2/quickie-darwin-arm64-0.4.2"
      sha256 "661044a9542c87dbabc5bcf349eafdfe481f1f874b40f6f51285ec2e8ed06e6f"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.4.2/quickie-darwin-amd64-0.4.2"
      sha256 "7cec316472f259c6d4ee839e023240c6c0d25552e709af6f86c9e5c8bd8d448b"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.4.2/quickie-linux-arm64-0.4.2"
      sha256 "bd48585ad9a419493132e382d41654c6f8b14ac384363ee44eacb9430d0c7068"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.4.2/quickie-linux-amd64-0.4.2"
      sha256 "d66f66e704783ec3a9ddc5af8a35454647d40e7f98b2481d23282609d629ab7a"
    end
  end

  resource "codex-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.4.2/quickie-codex-plugin-0.4.2.zip"
    sha256 "de7280a88a76346b2bb7e369dcf5e2b9dfffc725d0eb04de9d5965ba26f48c26"
  end

  resource "claude-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.4.2/quickie-claude-plugin-0.4.2.zip"
    sha256 "3439af2e8a7dd7c0d29f6e81f767d79943486814313344e714c8266a882282d8"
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
