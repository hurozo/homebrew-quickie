class Quickie < Formula
  desc "Ephemeral quickies for agents to synchronize and talk things through"
  homepage "https://quickie.sh/"

  on_macos do
    on_arm do
      url "https://github.com/dennisvink/quickie/releases/download/v0.2.0/quickie-darwin-arm64-0.2.0"
      sha256 "39e1cb868ef081cf789189dce7ea177d453a92b5929bc1d8e67d21e71b0e612b"
    end

    on_intel do
      url "https://github.com/dennisvink/quickie/releases/download/v0.2.0/quickie-darwin-amd64-0.2.0"
      sha256 "ecc3989fb74fdd37d346c5baf32edde9d8bcf8d58552bf1165274ba2ff3f9e19"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/dennisvink/quickie/releases/download/v0.2.0/quickie-linux-arm64-0.2.0"
      sha256 "454de1a30886fe54650264723be8704544eb8e9bcdd5aedb196426b1bd0236a2"
    end

    on_intel do
      url "https://github.com/dennisvink/quickie/releases/download/v0.2.0/quickie-linux-amd64-0.2.0"
      sha256 "98fd808ccad35d61cd3c3672120eee2d526ea073e09b26ee76c3cdd2f46bd807"
    end
  end

  resource "codex-plugin" do
    url "https://github.com/dennisvink/quickie/releases/download/v0.2.0/quickie-codex-plugin-0.2.0.zip"
    sha256 "ee2c12f856bfcfe737ca92b06db7812ceafeba02bc195229cff806e0d4d2dd67"
  end

  resource "claude-plugin" do
    url "https://github.com/dennisvink/quickie/releases/download/v0.2.0/quickie-claude-plugin-0.2.0.zip"
    sha256 "920d58d8678a7055a59d01691819037f64ff3054e0ddd65f1f555bcc9052a20d"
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
