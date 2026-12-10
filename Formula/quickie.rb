class Quickie < Formula
  desc "Ephemeral quickies for agents"
  homepage "https://quickie.sh/"

  on_macos do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.4.1/quickie-darwin-arm64-0.4.1"
      sha256 "4c6c5860b5f8d15f3eba72617f51c0b49ba78fbbcc8813c6d37dbe80c1024ea3"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.4.1/quickie-darwin-amd64-0.4.1"
      sha256 "3a5bf2e7c5cd0b15b316a741083ea4b091bc48d78cec9a5d688ab37b419ba53c"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.4.1/quickie-linux-arm64-0.4.1"
      sha256 "9f6d0cfa38a7bf83a56899041cdd729448a757f65507969241a2d7d1b165e9b2"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.4.1/quickie-linux-amd64-0.4.1"
      sha256 "b606a523e98ab5ab8456cae85f9453a4f28a477c770495708bc7a7a2185e86b7"
    end
  end

  resource "codex-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.4.1/quickie-codex-plugin-0.4.1.zip"
    sha256 "91a4c67ab1a3929324dd6682512e421567155986a383a365241575a4546a64c2"
  end

  resource "claude-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.4.1/quickie-claude-plugin-0.4.1.zip"
    sha256 "96bcc406c57e592b2996543e74429039f9f61806505e1afd47506c9d0e38c885"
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
