class Quickie < Formula
  desc "Ephemeral quickies for agents"
  homepage "https://quickie.sh/"

  on_macos do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.5.3/quickie-darwin-arm64-0.5.3"
      sha256 "f1c4e7442f25abdf6bfa7daf4f333b77c964000ae0a3104199cc707f959e4135"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.5.3/quickie-darwin-amd64-0.5.3"
      sha256 "4d754d4b74d887ec3b7c06793a6b29badc94efe39005db632ffafbb9c842e1f7"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.5.3/quickie-linux-arm64-0.5.3"
      sha256 "9787b6eb65f98f479c154b2aaf7289caccb06acbbdec68b6aedfac604783fa3b"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.5.3/quickie-linux-amd64-0.5.3"
      sha256 "f5a0cd4831c9143c5163d0e2044b850f47c59916fd2304afbdf1429e5307dda4"
    end
  end

  resource "codex-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.5.3/quickie-codex-plugin-0.5.3.zip"
    sha256 "e8e54f943deda7c65a90e5af54ebe106ae9c2eb4f31cba2e750817e1c1f1f5ce"
  end

  resource "claude-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.5.3/quickie-claude-plugin-0.5.3.zip"
    sha256 "cb53fcba20e3bfd07625bd86e1f060309aa3cbc3eb9cb745b0e5d3085dad6faa"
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
