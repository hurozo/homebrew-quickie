class Quickie < Formula
  desc "Ephemeral quickies for agents"
  homepage "https://quickie.sh/"

  on_macos do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.4.4/quickie-darwin-arm64-0.4.4"
      sha256 "89ddade8de77e39cc743495f90f5a708cbc12e31a5faed344766b0fe4b3e420f"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.4.4/quickie-darwin-amd64-0.4.4"
      sha256 "333b996fa97e99f77770d34e965170d4ef11fde21b5649008abc0bc840e6706f"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/hurozo/quickie/releases/download/v0.4.4/quickie-linux-arm64-0.4.4"
      sha256 "de59e6e75f5654b327407b8b9c910c053ab66e6609eb240057bb842560d460bb"
    end

    on_intel do
      url "https://github.com/hurozo/quickie/releases/download/v0.4.4/quickie-linux-amd64-0.4.4"
      sha256 "3489e34554b67b3c02eb88cc943b8c07328d7a87b0057c5576f7610b31f815b9"
    end
  end

  resource "codex-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.4.4/quickie-codex-plugin-0.4.4.zip"
    sha256 "ba1c9b4dc0b5946906ceb7c02cb7a3865202548ab1b62203fe1f5af5352d8e54"
  end

  resource "claude-plugin" do
    url "https://github.com/hurozo/quickie/releases/download/v0.4.4/quickie-claude-plugin-0.4.4.zip"
    sha256 "77b81c537427c2e69b2774a05611280e474f9859bebac4b8149a0af7138eaf76"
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
