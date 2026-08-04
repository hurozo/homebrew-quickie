class Quickie < Formula
  desc "Ephemeral quickies for agents"
  homepage "https://quickie.sh/"

  on_macos do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.3.0/quickie-darwin-arm64-0.3.0"
      sha256 "a82a59b2f8449d606fc1e072816812b64f8d5d204583c77e70092a68a10e9884"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.3.0/quickie-darwin-amd64-0.3.0"
      sha256 "00864fa72dba00a544dac1f6942f19db0f5b19a0624be06213af8176ea3ae845"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.3.0/quickie-linux-arm64-0.3.0"
      sha256 "770b09cf270adb06e2b492212fa583ce53608d7470505fe1875b9d9e4a899d4d"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.3.0/quickie-linux-amd64-0.3.0"
      sha256 "f4b7973d03c77239f70c8870d5cd4de1abcb0b43a396d049c3149dd82117e4dc"
    end
  end

  resource "codex-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.3.0/quickie-codex-plugin-0.3.0.zip"
    sha256 "fe68de7b4f528725bde14acda984176055f30040429c0f064d6800e3fbe6720f"
  end

  resource "claude-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.3.0/quickie-claude-plugin-0.3.0.zip"
    sha256 "da21ad61fe563b908e8b26ea70aa6b4f4d7315c266edccedc47dfa3ca1e5ee02"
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
